package com.blackrp.winterlauncher

import android.app.Activity
import android.os.Bundle
import android.widget.Button
import android.widget.ProgressBar
import android.widget.TextView
import android.widget.Toast
import org.json.JSONTokener
import java.io.BufferedInputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest
import java.util.concurrent.Executors
import java.util.zip.ZipInputStream

class LoadingActivity : Activity() {
    private val gamePackage = "com.storm.russia"
    private val archiveUrl = "https://raw.githubusercontent.com/antoxagromov263-stack/black-rp-winter-launcher/main/client-jsons.zip"
    // GitHub Git-blob SHA-256: SHA256("blob " + byteCount + NUL + fileBytes)
    private val expectedGitBlobSha = "c79b79edba5610a39b023b309119a691b4502d3e14e9a0fce52fac14e6baf998"
    private val executor = Executors.newSingleThreadExecutor()

    private lateinit var status: TextView
    private lateinit var details: TextView
    private lateinit var progress: ProgressBar
    private lateinit var continueButton: Button
    @Volatile private var loading = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        requestedOrientation = android.content.pm.ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
        setContentView(R.layout.activity_loading)

        status = findViewById(R.id.loadingStatus)
        details = findViewById(R.id.loadingDetails)
        progress = findViewById(R.id.loadingProgress)

        continueButton = findViewById(R.id.continueButton)
        continueButton.isEnabled = false
        continueButton.text = "ЗАГРУЗКА РЕСУРСОВ…"
        continueButton.setOnClickListener {
            if (!loading) downloadAndInstallArchive()
        }

        downloadAndInstallArchive()
    }

    private fun downloadAndInstallArchive() {
        if (loading) return
        loading = true
        runOnUiThread {
            continueButton.isEnabled = false
            continueButton.text = "ЗАГРУЗКА РЕСУРСОВ…"
        }
        executor.execute {
            val tempZip = File(cacheDir, "client-jsons.zip.part")
            val stagingDir = File(filesDir, "client-data-staging")
            try {
                updateUi("ЗАГРУЗКА РЕСУРСОВ", "Подключаемся к GitHub…", 0, true)
                val connection = (URL(archiveUrl).openConnection() as HttpURLConnection).apply {
                    connectTimeout = 15000
                    readTimeout = 20000
                    instanceFollowRedirects = true
                    setRequestProperty("User-Agent", "BLACK-RP-Winter-Launcher")
                }
                try {
                    connection.connect()
                    if (connection.responseCode !in 200..299) {
                        throw IllegalStateException("Сервер вернул HTTP ${connection.responseCode}")
                    }
                    val length = connection.contentLengthLong
                    if (length > MAX_ARCHIVE_BYTES) throw IllegalStateException("Архив слишком большой")
                    var received = 0L
                    connection.inputStream.use { input ->
                        FileOutputStream(tempZip).use { output ->
                            val buffer = ByteArray(16 * 1024)
                            while (true) {
                                val count = input.read(buffer)
                                if (count < 0) break
                                received += count
                                if (received > MAX_ARCHIVE_BYTES) throw IllegalStateException("Превышен лимит размера архива")
                                output.write(buffer, 0, count)
                                val percent = if (length > 0) ((received * 100 / length).toInt()).coerceIn(0, 100) else 0
                                updateUi("ЗАГРУЗКА РЕСУРСОВ", "${received / 1024} КБ получено", percent, false)
                            }
                        }
                    }
                } finally {
                    connection.disconnect()
                }

                updateUi("ПРОВЕРКА АРХИВА", "Проверяем целостность файла…", 100, true)
                if (gitBlobSha256(tempZip) != expectedGitBlobSha) {
                    throw IllegalStateException("Контрольная сумма архива не совпала")
                }

                if (stagingDir.exists()) stagingDir.deleteRecursively()
                if (!stagingDir.mkdirs()) throw IllegalStateException("Не удалось создать папку ресурсов")
                extractAndValidate(tempZip, stagingDir)

                val targetDir = File(filesDir, "client-data")
                val backupDir = File(filesDir, "client-data-old")
                if (backupDir.exists()) backupDir.deleteRecursively()
                if (targetDir.exists() && !targetDir.renameTo(backupDir)) {
                    throw IllegalStateException("Не удалось обновить папку ресурсов")
                }
                if (!stagingDir.renameTo(targetDir)) {
                    if (backupDir.exists()) backupDir.renameTo(targetDir)
                    throw IllegalStateException("Не удалось сохранить ресурсы")
                }
                if (backupDir.exists()) backupDir.deleteRecursively()
                updateUi("РЕСУРСЫ ГОТОВЫ", "JSON-файлы скачаны и проверены. Запускаем игровой мир…", 100, false)
                runOnUiThread {
                    if (!isFinishing && !isDestroyed) {
                        continueButton.isEnabled = true
                        continueButton.text = "ВОЙТИ В ИГРУ  →"
                        continueButton.setOnClickListener { openGame() }
                        window.decorView.postDelayed({ if (!isFinishing && !isDestroyed) openGame() }, 700)
                    }
                }
            } catch (e: Exception) {
                stagingDir.deleteRecursively()
                updateUi("НЕ УДАЛОСЬ ЗАГРУЗИТЬ", e.message ?: "Проверь подключение к интернету и попробуй снова.", 0, false)
                runOnUiThread {
                    if (!isFinishing && !isDestroyed) {
                        continueButton.isEnabled = true
                        continueButton.text = "ПОВТОРИТЬ ЗАГРУЗКУ"
                    }
                }
            } finally {
                loading = false
                tempZip.delete()
            }
        }
    }

    private fun openGame() {
        if (isFinishing || isDestroyed) return
        startActivity(android.content.Intent(this, GameActivity::class.java))
        finish()
    }

    private fun extractAndValidate(zipFile: File, destination: File) {
        var entries = 0
        var totalBytes = 0L
        val root = destination.canonicalFile
        ZipInputStream(BufferedInputStream(FileInputStream(zipFile))).use { zip ->
            while (true) {
                val entry = zip.nextEntry ?: break
                entries++
                if (entries > MAX_ENTRIES) throw IllegalStateException("В архиве слишком много файлов")
                val name = entry.name
                if (name.startsWith("/") || name.startsWith("\\") || name.contains("\\") ||
                    name.split("/").any { it == ".." || it.isEmpty() }) {
                    if (!(entry.isDirectory && name.endsWith("/"))) {
                        throw IllegalStateException("Недопустимый путь внутри архива")
                    }
                }
                val output = File(destination, name).canonicalFile
                if (!output.path.startsWith(root.path + File.separator)) {
                    throw IllegalStateException("Обнаружен небезопасный путь в архиве")
                }
                if (entry.isDirectory) {
                    if (!output.exists() && !output.mkdirs()) throw IllegalStateException("Не удалось создать папку")
                } else {
                    if (!name.endsWith(".json", ignoreCase = true)) {
                        throw IllegalStateException("В архиве найден файл не формата JSON")
                    }
                    output.parentFile?.let { if (!it.exists() && !it.mkdirs()) throw IllegalStateException("Не удалось создать папку") }
                    FileOutputStream(output).use { out ->
                        val buffer = ByteArray(8192)
                        var fileBytes = 0L
                        while (true) {
                            val count = zip.read(buffer)
                            if (count < 0) break
                            fileBytes += count
                            totalBytes += count
                            if (fileBytes > MAX_SINGLE_FILE_BYTES || totalBytes > MAX_EXPANDED_BYTES) {
                                throw IllegalStateException("Распакованные данные превышают допустимый размер")
                            }
                            out.write(buffer, 0, count)
                        }
                    }
                    val jsonText = output.readText(Charsets.UTF_8)
                    val tokener = JSONTokener(jsonText)
                    tokener.nextValue()
                    if (tokener.nextClean() != '\u0000') {
                        throw IllegalStateException("Файл содержит некорректный JSON: ${entry.name}")
                    }
                }
                zip.closeEntry()
                updateUi("ПРОВЕРКА РЕСУРСОВ", "Проверено файлов: $entries", 100, true)
            }
        }
        if (entries == 0) throw IllegalStateException("Архив пуст")
    }

    private fun gitBlobSha256(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        val prefix = "blob ${file.length()}\u0000".toByteArray(Charsets.UTF_8)
        digest.update(prefix)
        FileInputStream(file).use { input ->
            val buffer = ByteArray(16 * 1024)
            while (true) {
                val count = input.read(buffer)
                if (count < 0) break
                digest.update(buffer, 0, count)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }

    private fun updateUi(title: String, message: String, value: Int, indeterminate: Boolean) {
        runOnUiThread {
            if (isFinishing || isDestroyed) return@runOnUiThread
            status.text = title
            details.text = message
            progress.isIndeterminate = indeterminate
            if (!indeterminate) progress.progress = value
        }
    }

    override fun onDestroy() {
        executor.shutdownNow()
        super.onDestroy()
    }

    companion object {
        private const val MAX_ARCHIVE_BYTES = 8L * 1024 * 1024
        private const val MAX_EXPANDED_BYTES = 30L * 1024 * 1024
        private const val MAX_SINGLE_FILE_BYTES = 8L * 1024 * 1024
        private const val MAX_ENTRIES = 150
    }
}
