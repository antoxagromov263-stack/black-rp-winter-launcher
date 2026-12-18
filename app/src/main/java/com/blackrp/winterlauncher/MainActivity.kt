package com.blackrp.winterlauncher

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.widget.Button
import android.widget.TextView
import android.widget.Toast

class MainActivity : Activity() {
    private val gamePackage = "com.storm.russia"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        requestedOrientation = android.content.pm.ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
        setContentView(R.layout.activity_main)

        findViewById<TextView>(R.id.statusText).text =
            if (isInstalled()) "КЛИЕНТ НАЙДЕН • ГОТОВ К ЗАПУСКУ"
            else "КЛИЕНТ НЕ НАЙДЕН • УСТАНОВИ BLACK RP"

        findViewById<Button>(R.id.playButton).setOnClickListener {
            if (isInstalled()) {
                startActivity(Intent(this, LoadingActivity::class.java))
            } else {
                Toast.makeText(this, "Сначала установи официальный BLACK RP.", Toast.LENGTH_LONG).show()
            }
        }

        findViewById<Button>(R.id.aboutButton).setOnClickListener {
            Toast.makeText(this, "Неофициальный фанатский проект.", Toast.LENGTH_SHORT).show()
        }
    }

    private fun isInstalled(): Boolean = try {
        packageManager.getPackageInfo(gamePackage, PackageManager.PackageInfoFlags.of(0))
        true
    } catch (_: Exception) {
        false
    }
}