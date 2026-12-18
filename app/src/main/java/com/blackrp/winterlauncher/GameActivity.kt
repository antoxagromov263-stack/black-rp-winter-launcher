package com.blackrp.winterlauncher

import android.app.Activity
import android.content.Context
import android.opengl.GLES20
import android.opengl.GLSurfaceView
import android.opengl.Matrix
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import android.widget.FrameLayout
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.FloatBuffer
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10
import kotlin.math.cos
import kotlin.math.sin
import kotlin.math.sqrt
import kotlin.math.abs

class GameActivity : Activity() {
    private lateinit var gameSurface: GLSurfaceView

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        requestedOrientation = android.content.pm.ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
        window.decorView.systemUiVisibility = (View.SYSTEM_UI_FLAG_FULLSCREEN
                or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                or View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                or View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
                or View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN)
        val world = WorldRenderer()
        gameSurface = GLSurfaceView(this).apply {
            setEGLContextClientVersion(2)
            setRenderer(world)
            renderMode = GLSurfaceView.RENDERMODE_CONTINUOUSLY
        }
        val root = FrameLayout(this)
        root.addView(gameSurface, FrameLayout.LayoutParams(-1, -1))
        root.addView(GameHud(this, world), FrameLayout.LayoutParams(-1, -1))
        setContentView(root)
    }

    override fun onPause() {
        if (::gameSurface.isInitialized) gameSurface.onPause()
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        if (::gameSurface.isInitialized) gameSurface.onResume()
    }
}

private class WorldRenderer : GLSurfaceView.Renderer {
    @Volatile var moveX = 0f
    @Volatile var moveY = 0f
    @Volatile var jumping = false
    @Volatile var punching = false
    @Volatile var inCar = false
    @Volatile var playerX = 0f
    @Volatile var playerZ = 0f
    private var jumpHeight = 0f
    private var jumpVelocity = 0f
    private var punchTime = 0f
    private var program = 0
    private var positionHandle = 0
    private var colorHandle = 0
    private var mvpHandle = 0
    private val projection = FloatArray(16)
    private val view = FloatArray(16)
    private val vp = FloatArray(16)
    private val model = FloatArray(16)
    private val mvp = FloatArray(16)
    private lateinit var cube: FloatBuffer
    private var lastTime = System.nanoTime()

    override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {
        GLES20.glClearColor(0.48f, 0.78f, 0.96f, 1f)
        GLES20.glEnable(GLES20.GL_DEPTH_TEST)
        val vertices = floatArrayOf(
            -0.5f,-0.5f,0.5f, 0.5f,-0.5f,0.5f, 0.5f,0.5f,0.5f, -0.5f,-0.5f,0.5f, 0.5f,0.5f,0.5f, -0.5f,0.5f,0.5f,
            0.5f,-0.5f,-0.5f, -0.5f,-0.5f,-0.5f, -0.5f,0.5f,-0.5f, 0.5f,-0.5f,-0.5f, -0.5f,0.5f,-0.5f, 0.5f,0.5f,-0.5f,
            -0.5f,-0.5f,-0.5f, -0.5f,-0.5f,0.5f, -0.5f,0.5f,0.5f, -0.5f,-0.5f,-0.5f, -0.5f,0.5f,0.5f, -0.5f,0.5f,-0.5f,
            0.5f,-0.5f,0.5f, 0.5f,-0.5f,-0.5f, 0.5f,0.5f,-0.5f, 0.5f,-0.5f,0.5f, 0.5f,0.5f,-0.5f, 0.5f,0.5f,0.5f,
            -0.5f,0.5f,0.5f, 0.5f,0.5f,0.5f, 0.5f,0.5f,-0.5f, -0.5f,0.5f,0.5f, 0.5f,0.5f,-0.5f, -0.5f,0.5f,-0.5f,
            -0.5f,-0.5f,-0.5f, 0.5f,-0.5f,-0.5f, 0.5f,-0.5f,0.5f, -0.5f,-0.5f,-0.5f, 0.5f,-0.5f,0.5f, -0.5f,-0.5f,0.5f
        )
        cube = ByteBuffer.allocateDirect(vertices.size * 4).order(ByteOrder.nativeOrder()).asFloatBuffer()
        cube.put(vertices).position(0)
        val vertex = "attribute vec4 aPosition; uniform mat4 uMvp; void main(){ gl_Position=uMvp*aPosition; }"
        val fragment = "precision mediump float; uniform vec4 uColor; void main(){ gl_FragColor=uColor; }"
        val vs = shader(GLES20.GL_VERTEX_SHADER, vertex)
        val fs = shader(GLES20.GL_FRAGMENT_SHADER, fragment)
        val compileStatus = IntArray(1)
        GLES20.glGetShaderiv(vs, GLES20.GL_COMPILE_STATUS, compileStatus, 0)
        if (compileStatus[0] == 0) throw IllegalStateException("Vertex shader compilation failed: ${GLES20.glGetShaderInfoLog(vs)}")
        GLES20.glGetShaderiv(fs, GLES20.GL_COMPILE_STATUS, compileStatus, 0)
        if (compileStatus[0] == 0) throw IllegalStateException("Fragment shader compilation failed: ${GLES20.glGetShaderInfoLog(fs)}")
        program = GLES20.glCreateProgram()
        GLES20.glAttachShader(program, vs); GLES20.glAttachShader(program, fs); GLES20.glLinkProgram(program)
        val linkStatus = IntArray(1)
        GLES20.glGetProgramiv(program, GLES20.GL_LINK_STATUS, linkStatus, 0)
        if (linkStatus[0] == 0) throw IllegalStateException("Shader program link failed: ${GLES20.glGetProgramInfoLog(program)}")
        GLES20.glDeleteShader(vs); GLES20.glDeleteShader(fs)
        positionHandle = GLES20.glGetAttribLocation(program, "aPosition")
        colorHandle = GLES20.glGetUniformLocation(program, "uColor")
        mvpHandle = GLES20.glGetUniformLocation(program, "uMvp")
    }

    private fun shader(type: Int, source: String): Int {
        val id = GLES20.glCreateShader(type)
        GLES20.glShaderSource(id, source); GLES20.glCompileShader(id)
        return id
    }

    override fun onSurfaceChanged(gl: GL10?, width: Int, height: Int) {
        GLES20.glViewport(0, 0, width, height)
        Matrix.perspectiveM(projection, 0, 55f, width.toFloat() / height.coerceAtLeast(1), 0.1f, 120f)
    }

    override fun onDrawFrame(gl: GL10?) {
        val now = System.nanoTime()
        val dt = ((now - lastTime) / 1e9).toFloat().coerceIn(0f, 0.05f)
        lastTime = now
        val speed = if (inCar) 8f else 3.2f
        playerX = (playerX + moveX * speed * dt).coerceIn(-24f, 24f)
        playerZ = (playerZ - moveY * speed * dt).coerceIn(-34f, 34f)
        if (jumping && jumpHeight <= 0.01f) jumpVelocity = 5.2f
        jumpHeight = (jumpHeight + jumpVelocity * dt).coerceAtLeast(0f)
        jumpVelocity -= 12f * dt
        if (jumpHeight == 0f) jumpVelocity = 0f
        if (punching) punchTime = 0.22f
        punchTime = (punchTime - dt).coerceAtLeast(0f)

        GLES20.glClear(GLES20.GL_COLOR_BUFFER_BIT or GLES20.GL_DEPTH_BUFFER_BIT)
        val eyeX = playerX
        val eyeY = 5.1f
        val eyeZ = playerZ + 9.5f
        Matrix.setLookAtM(view, 0, eyeX, eyeY, eyeZ, playerX, 0.7f, playerZ - 1.8f, 0f, 1f, 0f)
        Matrix.multiplyMM(vp, 0, projection, 0, view, 0)
        GLES20.glUseProgram(program)
        GLES20.glEnableVertexAttribArray(positionHandle)
        cube.position(0)
        GLES20.glVertexAttribPointer(positionHandle, 3, GLES20.GL_FLOAT, false, 12, cube)

        box(0f,-0.25f,0f,90f,0.4f,100f, floatArrayOf(0.24f,0.58f,0.28f,1f))
        box(0f,-0.02f,0f,9f,0.08f,100f, floatArrayOf(0.20f,0.22f,0.24f,1f))
        box(0f,0.04f,0f,0.16f,0.02f,100f, floatArrayOf(0.95f,0.82f,0.35f,1f))
        for (z in -40..40 step 8) {
            box(-5.1f,0.02f,z.toFloat(),1.1f,0.12f,7f, floatArrayOf(0.72f,0.72f,0.68f,1f))
            box(5.1f,0.02f,z.toFloat(),1.1f,0.12f,7f, floatArrayOf(0.72f,0.72f,0.68f,1f))
        }
        // Straight sidewalks and a regular two-sided residential block layout.
        box(-6.0f,0.03f,0f,2.0f,0.16f,100f,floatArrayOf(0.68f,0.70f,0.65f,1f))
        box(6.0f,0.03f,0f,2.0f,0.16f,100f,floatArrayOf(0.68f,0.70f,0.65f,1f))
        for (z in -36..36 step 12) {
            for (side in listOf(-1f,1f)) {
                val bx=side*11.2f
                val bz=z.toFloat()
                val h=4.8f+(abs(z+48)%3)*0.7f
                val wall=if(z%24==0) floatArrayOf(0.88f,0.79f,0.65f,1f) else floatArrayOf(0.72f,0.82f,0.85f,1f)
                box(bx,h/2f,bz,7.0f,h,8.0f,wall)
                box(bx,h+0.16f,bz,7.35f,0.32f,8.35f,floatArrayOf(0.30f,0.37f,0.42f,1f))
                // Front facade: evenly spaced windows, entrance and subtle trim.
                for (wx in -1..1) {
                    box(bx+wx*2.0f,1.45f,bz-4.06f,1.05f,1.15f,0.10f,floatArrayOf(0.16f,0.43f,0.57f,1f))
                    box(bx+wx*2.0f,3.35f,bz-4.06f,1.05f,1.10f,0.10f,floatArrayOf(0.16f,0.43f,0.57f,1f))
                    box(bx+wx*2.0f,1.45f,bz-4.13f,1.14f,0.08f,0.12f,floatArrayOf(0.92f,0.88f,0.76f,1f))
                }
                box(bx,0.92f,bz-4.12f,1.15f,1.82f,0.16f,floatArrayOf(0.34f,0.24f,0.19f,1f))
                box(bx,1.92f,bz-4.22f,1.35f,0.12f,0.20f,floatArrayOf(0.90f,0.77f,0.50f,1f))
                box(bx, h+0.42f,bz,1.0f,0.22f,1.0f,floatArrayOf(0.82f,0.27f,0.20f,1f))
                // Side wall windows add depth when the camera moves.
                box(bx+side*3.56f,2.0f,bz,0.10f,1.0f,1.25f,floatArrayOf(0.16f,0.43f,0.57f,1f))
                tree(side*7.9f,bz+4.0f)
                // Street lamps along the curb.
                box(side*6.8f,1.8f,bz-3.5f,0.12f,3.6f,0.12f,floatArrayOf(0.20f,0.23f,0.26f,1f))
                box(side*6.8f,3.65f,bz-3.5f,0.62f,0.16f,0.42f,floatArrayOf(0.98f,0.88f,0.58f,1f))
            }
        }
        if (inCar) drawCar(playerX, 0f, playerZ)
        else drawPerson(playerX, jumpHeight, playerZ)
        drawCar(4.0f,0f,-5.5f)
        GLES20.glDisableVertexAttribArray(positionHandle)
    }

    private fun tree(x: Float,z: Float) {
        box(x,0.9f,z,0.34f,1.8f,0.34f,floatArrayOf(0.38f,0.22f,0.12f,1f))
        box(x,2.1f,z,2.0f,2.2f,2.0f,floatArrayOf(0.12f,0.43f,0.22f,1f))
        box(x,3.0f,z,1.35f,1.4f,1.35f,floatArrayOf(0.17f,0.54f,0.26f,1f))
    }

    private fun drawPerson(x: Float, jump: Float, z: Float) {
        val y = jump
        box(x,0.62f+y,z,0.42f,0.82f,0.34f,floatArrayOf(0.10f,0.28f,0.55f,1f))
        box(x,1.28f+y,z,0.62f,0.66f,0.38f,floatArrayOf(0.10f,0.42f,0.76f,1f))
        box(x,1.78f+y,z,0.46f,0.46f,0.44f,floatArrayOf(0.88f,0.66f,0.49f,1f))
        box(x,2.02f+y,z,0.48f,0.14f,0.46f,floatArrayOf(0.12f,0.13f,0.17f,1f))
        box(x-0.18f,0.12f+y,z,0.20f,0.32f,0.24f,floatArrayOf(0.08f,0.10f,0.16f,1f))
        box(x+0.18f,0.12f+y,z,0.20f,0.32f,0.24f,floatArrayOf(0.08f,0.10f,0.16f,1f))
        val arm = if (punchTime>0f) 0.62f else 0.28f
        box(x-0.42f,1.28f+y,z,0.18f,arm,0.20f,floatArrayOf(0.84f,0.61f,0.45f,1f))
        box(x+0.42f,1.28f+y,z,0.18f,0.55f,0.20f,floatArrayOf(0.84f,0.61f,0.45f,1f))
    }

    private fun drawCar(x: Float,y: Float,z: Float) {
        box(x,0.48f+y,z,2.05f,0.72f,3.5f,floatArrayOf(0.82f,0.12f,0.12f,1f))
        box(x,1.02f+y,z+0.12f,1.55f,0.72f,1.75f,floatArrayOf(0.10f,0.25f,0.34f,1f))
        box(x,0.38f+y,z-1.79f,1.92f,0.22f,0.18f,floatArrayOf(0.92f,0.88f,0.66f,1f))
        box(x-0.94f,0.35f+y,z-0.95f,0.28f,0.58f,0.66f,floatArrayOf(0.06f,0.07f,0.08f,1f))
        box(x+0.94f,0.35f+y,z-0.95f,0.28f,0.58f,0.66f,floatArrayOf(0.06f,0.07f,0.08f,1f))
        box(x-0.94f,0.35f+y,z+1.05f,0.28f,0.58f,0.66f,floatArrayOf(0.06f,0.07f,0.08f,1f))
        box(x+0.94f,0.35f+y,z+1.05f,0.28f,0.58f,0.66f,floatArrayOf(0.06f,0.07f,0.08f,1f))
    }

    private fun box(x: Float,y: Float,z: Float,sx: Float,sy: Float,sz: Float,c: FloatArray) {
        Matrix.setIdentityM(model,0)
        Matrix.translateM(model,0,x,y,z)
        Matrix.scaleM(model,0,sx,sy,sz)
        Matrix.multiplyMM(mvp,0,vp,0,model,0)
        GLES20.glUniformMatrix4fv(mvpHandle,1,false,mvp,0)
        GLES20.glUniform4fv(colorHandle,1,c,0)
        GLES20.glDrawArrays(GLES20.GL_TRIANGLES,0,36)
    }
}

private class GameHud(context: Context, private val world: WorldRenderer) : View(context) {
    private var joyX = 0f
    private var joyY = 0f
    private var activePointer = -1
    private val p = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG)
    private val cyan = android.graphics.Color.rgb(102,220,255)
    private fun panel(c: android.graphics.Canvas, l: Float,t: Float,r: Float,b: Float) {
        p.color = android.graphics.Color.argb(190,7,19,34); c.drawRoundRect(l,t,r,b,22f,22f,p)
        p.style=android.graphics.Paint.Style.STROKE; p.strokeWidth=2f; p.color=android.graphics.Color.argb(150,cyan shr 16 and 255,cyan shr 8 and 255,cyan and 255)
        c.drawRoundRect(l,t,r,b,22f,22f,p); p.style=android.graphics.Paint.Style.FILL
    }
    private fun text(c: android.graphics.Canvas,s: String,x: Float,y: Float,size: Float,color: Int=android.graphics.Color.WHITE) {
        p.color=color;p.textSize=size;p.typeface=android.graphics.Typeface.create("sans-serif",android.graphics.Typeface.BOLD);c.drawText(s,x,y,p)
    }
    override fun onDraw(c: android.graphics.Canvas) {
        super.onDraw(c)
        val w=width.toFloat(); val h=height.toFloat()
        // Detailed top-down minimap with road grid, block footprints and player marker.
        panel(c,20f,20f,204f,194f)
        p.color=android.graphics.Color.rgb(28,55,59);c.drawRoundRect(31f,31f,193f,183f,15f,15f,p)
        p.color=android.graphics.Color.rgb(67,112,83);c.drawRect(35f,35f,189f,179f,p)
        // Main avenue and crossing streets.
        p.color=android.graphics.Color.rgb(54,65,72);c.drawRect(94f,34f,130f,180f,p)
        c.drawRect(35f,94f,189f,116f,p)
        p.color=android.graphics.Color.rgb(225,204,137);p.strokeWidth=2f
        c.drawLine(112f,36f,112f,178f,p);c.drawLine(36f,105f,188f,105f,p)
        // Building footprints are drawn at the same regular positions as the 3D city.
        val blocks=floatArrayOf(48f,49f,70f,69f,145f,49f,167f,69f,48f,129f,70f,150f,145f,129f,167f,150f)
        p.color=android.graphics.Color.rgb(211,190,157)
        var bi=0
        while(bi<blocks.size) { c.drawRoundRect(blocks[bi],blocks[bi+1],blocks[bi]+15f,blocks[bi+1]+13f,3f,3f,p); bi+=2 }
        p.color=android.graphics.Color.rgb(111,184,207)
        c.drawCircle(56f,55f,3f,p);c.drawCircle(178f,55f,3f,p);c.drawCircle(56f,163f,3f,p);c.drawCircle(178f,163f,3f,p)
        // Player position is clamped to the visible district map.
        p.color=android.graphics.Color.argb(110,0,0,0);c.drawCircle(112f,105f,9f,p)
        p.color=cyan;c.drawCircle((112f+world.playerX*2.0f).coerceIn(39f,185f),(105f-world.playerZ*1.65f).coerceIn(39f,175f),5.5f,p)
        p.color=android.graphics.Color.WHITE;p.style=android.graphics.Paint.Style.STROKE;p.strokeWidth=1.5f
        c.drawCircle((112f+world.playerX*2.0f).coerceIn(39f,185f),(105f-world.playerZ*1.65f).coerceIn(39f,175f),9f,p);p.style=android.graphics.Paint.Style.FILL
        text(c,"SUNSET BAY  •  MAP",32f,188f,10f,cyan)
        panel(c,w-270f,22f,w-22f,92f)
        text(c,"$  12 500",w-245f,62f,24f,android.graphics.Color.rgb(132,244,190))
        text(c,"HP  100     LVL  01",w-245f,82f,11f)
        text(c,if(world.inCar) "В АВТОМОБИЛЕ" else "SUNSET BAY  •  12:45",w/2-85f,36f,13f,android.graphics.Color.WHITE)

        val jx=112f; val jy=h-116f
        p.color=android.graphics.Color.argb(95,5,12,22);c.drawCircle(jx,jy,76f,p)
        p.color=android.graphics.Color.argb(170,cyan shr 16 and 255,cyan shr 8 and 255,cyan and 255);c.drawCircle(jx+joyX*42f,jy+joyY*42f,31f,p)
        p.color=android.graphics.Color.argb(110,255,255,255);p.style=android.graphics.Paint.Style.STROKE;p.strokeWidth=2f;c.drawCircle(jx,jy,76f,p);p.style=android.graphics.Paint.Style.FILL
        button(c,w-100f,h-112f,54f,"↑",cyan)
        button(c,w-220f,h-82f,43f,"F",android.graphics.Color.rgb(255,174,88))
        button(c,w-330f,h-82f,43f,if(world.inCar) "E" else "CAR",android.graphics.Color.rgb(125,194,255))
        text(c,"JUMP",w-126f,h-35f,11f)
        text(c,"PUNCH",w-252f,h-25f,10f)
        text(c,if(world.inCar) "EXIT" else "DRIVE",w-363f,h-25f,10f)
    }
    private fun button(c: android.graphics.Canvas,x: Float,y: Float,r: Float,label: String,color: Int) {
        p.color=android.graphics.Color.argb(175,10,25,42);c.drawCircle(x,y,r+5,p)
        p.color=color;c.drawCircle(x,y,r,p)
        p.color=android.graphics.Color.WHITE;p.textSize=if(label.length>1) 17f else 25f;p.typeface=android.graphics.Typeface.DEFAULT_BOLD
        val tw=p.measureText(label);c.drawText(label,x-tw/2,y+8f,p)
    }
    override fun onTouchEvent(e: MotionEvent): Boolean {
        val w=width.toFloat(); val h=height.toFloat()
        when(e.actionMasked) {
            MotionEvent.ACTION_DOWN, MotionEvent.ACTION_POINTER_DOWN -> {
                val i=e.actionIndex; val x=e.getX(i); val y=e.getY(i)
                if(x<w*0.38f && y>h*0.48f) { activePointer=e.getPointerId(i); updateJoy(x,y); return true }
                if(x>w-150f && y>h-190f) { world.jumping=true; postDelayed({world.jumping=false},180); return true }
                if(x>w-285f && x<w-175f && y>h-155f) { world.punching=true; postDelayed({world.punching=false},220); return true }
                if(x>w-390f && x<w-285f && y>h-155f) { world.inCar=!world.inCar; invalidate(); return true }
                return true
            }
            MotionEvent.ACTION_MOVE -> {
                if(activePointer!=-1) {
                    val i=(0 until e.pointerCount).firstOrNull{e.getPointerId(it)==activePointer}
                    if(i!=null) updateJoy(e.getX(i),e.getY(i))
                }
                return true
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_POINTER_UP, MotionEvent.ACTION_CANCEL -> {
                if(e.getPointerId(e.actionIndex)==activePointer) { activePointer=-1; joyX=0f;joyY=0f;world.moveX=0f;world.moveY=0f;invalidate() }
                return true
            }
        }
        return true
    }
    private fun updateJoy(x: Float,y: Float) {
        val dx=x-112f; val dy=y-(height-116f); val len=sqrt(dx*dx+dy*dy).coerceAtLeast(1f)
        joyX=(dx/len).coerceIn(-1f,1f)*(len/76f).coerceAtMost(1f)
        joyY=(dy/len).coerceIn(-1f,1f)*(len/76f).coerceAtMost(1f)
        world.moveX=joyX;world.moveY=joyY;invalidate()
    }
}
