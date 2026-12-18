package com.blackrp.winterlauncher

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.LinearGradient
import android.graphics.Shader
import android.util.AttributeSet
import android.view.View

class LoadingBackdrop @JvmOverloads constructor(c: Context, a: AttributeSet? = null) : View(c, a) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        paint.shader = LinearGradient(0f, 0f, width.toFloat(), height.toFloat(),
            intArrayOf(0xFF080D20.toInt(), 0xFF18294B.toInt(), 0xFF10152B.toInt()),
            null, Shader.TileMode.CLAMP)
        canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), paint)
        paint.shader = null
        paint.color = 0xFF253E66.toInt()
        val cx = width * 0.78f
        val cy = height * 0.5f
        for (i in 0..5) {
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = (1 + i).toFloat()
            paint.alpha = 90 - i * 10
            canvas.drawCircle(cx, cy, (70 + i * 36).toFloat(), paint)
        }
        paint.style = Paint.Style.FILL
        paint.alpha = 255
        for (i in 0 until 75) {
            paint.color = if (i % 5 == 0) 0xFFE6F4FF.toInt() else 0x887CBCEB.toInt()
            val x = ((i * 97) % 991) / 991f * width
            val y = ((i * 151) % 983) / 983f * height
            canvas.drawCircle(x, y, (i % 3 + 1).toFloat(), paint)
        }
    }
}