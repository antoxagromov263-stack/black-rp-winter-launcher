package com.blackrp.winterlauncher

import android.app.Activity
import android.content.pm.PackageManager
import android.os.Bundle
import android.widget.Button
import android.widget.TextView
import android.widget.Toast

class LoadingActivity : Activity() {
    private val gamePackage = "com.storm.russia"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        requestedOrientation = android.content.pm.ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
        setContentView(R.layout.activity_loading)

        findViewById<TextView>(R.id.loadingStatus).text =
            "ПОДГОТОВКА ЗАВЕРШЕНА ЧАСТИЧНО"
        findViewById<TextView>(R.id.loadingDetails).text =
            "Источник файлов пока не подключён. Когда добавим ресурсы в GitHub, здесь появится настоящая загрузка с прогрессом."

        findViewById<Button>(R.id.continueButton).setOnClickListener {
            val launchIntent = packageManager.getLaunchIntentForPackage(gamePackage)
            if (launchIntent != null) {
                startActivity(launchIntent)
                finish()
            } else {
                Toast.makeText(this, "BLACK RP не найден на устройстве.", Toast.LENGTH_LONG).show()
            }
        }
    }
}