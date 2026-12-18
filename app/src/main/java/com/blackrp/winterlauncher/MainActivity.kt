package com.blackrp.winterlauncher

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import android.widget.Button
import android.widget.TextView

class MainActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        requestedOrientation = android.content.pm.ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
        setContentView(R.layout.activity_main)
        findViewById<TextView>(R.id.statusText).text = "FROST DISTRICT • ЛЕТНИЙ ПРОТОТИП"
        findViewById<Button>(R.id.playButton).setOnClickListener {
            startActivity(Intent(this, LoadingActivity::class.java))
        }
        findViewById<Button>(R.id.aboutButton).setOnClickListener {
            android.widget.Toast.makeText(this, "FROST DISTRICT — собственный игровой мир. Версия 0.1", android.widget.Toast.LENGTH_SHORT).show()
        }
    }
}
