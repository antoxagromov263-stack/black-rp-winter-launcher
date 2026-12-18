package com.blackrp.winterlauncher
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.LinearGradient
import android.graphics.Shader
import android.util.AttributeSet
import android.view.View
class WinterBackdrop @JvmOverloads constructor(c:Context,a:AttributeSet?=null):View(c,a) {
 private val p=Paint(Paint.ANTI_ALIAS_FLAG)
 override fun onDraw(canvas:Canvas) {
  super.onDraw(canvas)
  p.shader=LinearGradient(0f,0f,width.toFloat(),height.toFloat(),intArrayOf(0xFF061426.toInt(),0xFF10385B.toInt(),0xFF07182B.toInt()),null,Shader.TileMode.CLAMP)
  canvas.drawRect(0f,0f,width.toFloat(),height.toFloat(),p); p.shader=null
  p.color=0xFF102D49.toInt()
  val base=height*0.68f
  val hs=intArrayOf(100,160,120,190,135,170,110,150); val bw=width/8f
  hs.forEachIndexed { i,h -> canvas.drawRect(i*bw,base-h*resources.displayMetrics.density,(i+1)*bw+2,height.toFloat(),p) }
  for(i in 0 until 110) { p.color=if(i%6==0) 0xFFE6FAFF.toInt() else 0x99D7F2FF.toInt(); val x=((i*73)%997)/997f*width; val y=((i*137)%991)/991f*height; canvas.drawCircle(x,y,(i%3+1).toFloat()*resources.displayMetrics.density,p) }
 }
}
