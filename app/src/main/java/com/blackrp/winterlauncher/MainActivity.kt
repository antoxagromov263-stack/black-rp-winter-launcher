package com.blackrp.winterlauncher
import android.app.Activity
import android.os.Bundle
import android.content.pm.PackageManager
import android.widget.Button
import android.widget.TextView
import android.widget.Toast
class MainActivity: Activity() {
 private val gamePackage="com.storm.russia"
 override fun onCreate(savedInstanceState: Bundle?) {
  super.onCreate(savedInstanceState); setContentView(R.layout.activity_main)
  val status=findViewById<TextView>(R.id.statusText)
  status.text=if(isInstalled()) "BLACK RP найден. Можно запускать игру." else "BLACK RP не найден. Установи официальный клиент отдельно."
  findViewById<Button>(R.id.playButton).setOnClickListener {
   val intent=packageManager.getLaunchIntentForPackage(gamePackage)
   if(intent!=null) startActivity(intent) else Toast.makeText(this,"Сначала установи официальный BLACK RP.",Toast.LENGTH_LONG).show()
  }
  findViewById<Button>(R.id.aboutButton).setOnClickListener {
   Toast.makeText(this,"Неофициальный фанатский лаунчер. Не связан с владельцами BLACK RP.",Toast.LENGTH_LONG).show()
  }
 }
 private fun isInstalled():Boolean = try {
  packageManager.getPackageInfo(gamePackage, PackageManager.PackageInfoFlags.of(0)); true
 } catch (_:Exception) { false }
}
