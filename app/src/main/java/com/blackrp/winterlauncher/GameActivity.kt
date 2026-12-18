package com.blackrp.winterlauncher

import android.app.Activity
import android.app.AlertDialog
import android.content.Intent
import android.content.Context
import android.opengl.GLES20
import android.opengl.GLSurfaceView
import android.opengl.Matrix
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import android.widget.EditText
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
    @Volatile var running = false
    @Volatile var inCar = false
    @Volatile var graphicsQuality = 1 // 0=low, 1=medium, 2=high
    private var carIndex = -1
    private val parkedCars = listOf(-3.2f to -18f, 3.2f to 30f, -23.5f to -53f)
    @Volatile var playerX = 0f
    @Volatile var playerZ = 0f
    private var jumpHeight = 0f
    private var jumpVelocity = 0f
    private var gaitPhase = 0f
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

    fun canUseVehicle(): Boolean {
        if (inCar) return true
        return parkedCars.any { car ->
            val dx = playerX - car.first
            val dz = playerZ - car.second
            dx * dx + dz * dz <= 49f
        }
    }

    fun toggleVehicle() {
        if (inCar) {
            inCar = false
            carIndex = -1
            return
        }
        val nearest = parkedCars.indices.minByOrNull { index ->
            val car = parkedCars[index]
            val dx = playerX - car.first
            val dz = playerZ - car.second
            dx * dx + dz * dz
        } ?: return
        val car = parkedCars[nearest]
        val dx = playerX - car.first
        val dz = playerZ - car.second
        if (dx * dx + dz * dz <= 49f) {
            carIndex = nearest
            playerX = car.first
            playerZ = car.second
            inCar = true
            running = false
        }
    }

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
        val moving = sqrt(moveX*moveX + moveY*moveY).coerceIn(0f,1f)
        val speed = if (inCar) 8f else if (running) 6.2f else 3.5f
        // Move on each axis separately so the character can slide along building walls.
        val nextX = (playerX + moveX * speed * dt).coerceIn(-56f, 56f)
        val nextZ = (playerZ - moveY * speed * dt).coerceIn(-82f, 82f)
        if (!isInsideBuilding(nextX, playerZ)) playerX = nextX
        if (!isInsideBuilding(playerX, nextZ)) playerZ = nextZ
        if (moving > 0.04f) gaitPhase += dt * (if (running) 13f else 8f) * moving
        if (jumping && jumpHeight <= 0.01f) jumpVelocity = 5.2f
        jumpHeight = (jumpHeight + jumpVelocity * dt).coerceAtLeast(0f)
        jumpVelocity -= 12f * dt
        if (jumpHeight == 0f) jumpVelocity = 0f
        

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

        // Expanded district ground, avenue and a connected street grid.
        box(0f,-0.25f,0f,150f,0.4f,200f,floatArrayOf(0.24f,0.56f,0.29f,1f))
        box(0f,-0.02f,0f,10f,0.08f,200f,floatArrayOf(0.19f,0.21f,0.23f,1f))
        box(0f,0.04f,0f,0.14f,0.02f,200f,floatArrayOf(0.96f,0.79f,0.31f,1f))
        for (xRoad in listOf(-40f,-20f,20f,40f)) {
            box(xRoad,-0.01f,0f,7.5f,0.09f,200f,floatArrayOf(0.20f,0.22f,0.24f,1f))
            for (z in -90..90 step 12) box(xRoad-0.8f,0.045f,z.toFloat(),0.12f,0.02f,5f,floatArrayOf(0.91f,0.88f,0.77f,1f))
        }
        for (zRoad in listOf(-72f,-48f,-24f,0f,24f,48f,72f)) {
            box(0f,-0.005f,zRoad,150f,0.09f,7.5f,floatArrayOf(0.20f,0.22f,0.24f,1f))
            for (x in -70..70 step 12) box(x.toFloat(),0.045f,zRoad-0.8f,5f,0.02f,0.12f,floatArrayOf(0.91f,0.88f,0.77f,1f))
        }
        // Sidewalk ribbons alongside the central avenue.
        box(-6.2f,0.03f,0f,2.0f,0.16f,200f,floatArrayOf(0.68f,0.70f,0.66f,1f))
        box(6.2f,0.03f,0f,2.0f,0.16f,200f,floatArrayOf(0.68f,0.70f,0.66f,1f))
        // Repeating residential and commercial blocks with layered facade details.
        for (z in -84..84 step 24) {
            for (side in listOf(-1f,1f)) {
                for (lane in 0..1) {
                    val bx=side*(13.5f+lane*14.5f)
                    val bz=z.toFloat()
                    val h=if(lane==0) 5.4f+(abs(z/24)%3)*0.8f else 7.0f+(abs(z/24)%2)*1.4f
                    val wall=when((abs(z/24)+lane)%4){0->floatArrayOf(0.88f,0.78f,0.64f,1f);1->floatArrayOf(0.70f,0.81f,0.84f,1f);2->floatArrayOf(0.82f,0.83f,0.76f,1f);else->floatArrayOf(0.77f,0.70f,0.65f,1f)}
                    box(bx,h/2f,bz,8.4f,h,10.5f,wall)
                    // Contrasting facade bands and corner trims.
                    for (floorBand in 1..(h/2.5f).toInt()) {
                        val bandY = floorBand * 2.5f
                        if (bandY < h - 0.25f) box(bx,bandY,bz-5.34f,8.35f,0.10f,0.12f,floatArrayOf(0.48f,0.49f,0.47f,1f))
                    }
                    box(bx-4.12f,h/2f,bz-5.34f,0.16f,h,0.16f,floatArrayOf(0.91f,0.86f,0.74f,1f))
                    box(bx+4.12f,h/2f,bz-5.34f,0.16f,h,0.16f,floatArrayOf(0.91f,0.86f,0.74f,1f))
                    box(bx,h+0.18f,bz,8.8f,0.36f,10.9f,floatArrayOf(0.28f,0.34f,0.39f,1f))
                    box(bx,h+0.42f,bz,2.0f,0.18f,2.2f,floatArrayOf(0.73f,0.24f,0.18f,1f))
                    for (floor in 0..1) for (wx in -1..1) {
                        val wy=1.5f+floor*2.35f
                        box(bx+wx*2.55f,wy,bz-5.31f,1.18f,1.12f,0.10f,floatArrayOf(0.12f,0.39f,0.54f,1f))
                        box(bx+wx*2.55f,wy,bz-5.39f,1.27f,0.08f,0.12f,floatArrayOf(0.91f,0.87f,0.75f,1f))
                        box(bx+wx*2.55f,wy,bz+5.31f,1.18f,1.12f,0.10f,floatArrayOf(0.12f,0.39f,0.54f,1f))
                        if (graphicsQuality >= 1) box(bx+wx*2.55f,wy-0.60f,bz-5.48f,1.34f,0.08f,0.30f,floatArrayOf(0.54f,0.57f,0.56f,1f))
                    }
                    box(bx,0.95f,bz-5.38f,1.25f,1.85f,0.16f,floatArrayOf(0.34f,0.23f,0.17f,1f))
                    box(bx,1.95f,bz-5.48f,1.45f,0.12f,0.18f,floatArrayOf(0.92f,0.76f,0.48f,1f))
                    // Shopfront sign and awning for street-level variety.
                    if(lane==0) {
                        box(bx,2.65f,bz-5.43f,3.1f,0.42f,0.16f,floatArrayOf(0.12f,0.34f,0.43f,1f))
                        box(bx,2.30f,bz-5.55f,3.5f,0.16f,0.42f,floatArrayOf(0.83f,0.31f,0.20f,1f))
                    }
                    tree(side*8.0f,bz+7.0f)
                    box(side*7.0f,1.8f,bz-7f,0.12f,3.6f,0.12f,floatArrayOf(0.20f,0.23f,0.26f,1f))
                    box(side*7.0f,3.65f,bz-7f,0.62f,0.16f,0.42f,floatArrayOf(0.98f,0.88f,0.58f,1f))
                }
            }
        }
        // Parked traffic gives the expanded district scale and life.
        for (index in parkedCars.indices) {
            if (!inCar || index != carIndex) {
                val car = parkedCars[index]
                drawCar(car.first,0f,car.second)
            }
        }
        if (inCar) drawCar(playerX,0f,playerZ) else drawPerson(playerX,jumpHeight,playerZ,gaitPhase,moving)
        GLES20.glDisableVertexAttribArray(positionHandle)
    }

    private fun isInsideBuilding(x: Float, z: Float): Boolean {
        // Match the footprint positions used by the existing Sunset Bay city blocks.
        for (blockZ in -84..84 step 24) {
            for (side in listOf(-1f, 1f)) {
                for (lane in 0..1) {
                    val buildingX = side * (13.5f + lane * 14.5f)
                    if (abs(x - buildingX) < 4.85f && abs(z - blockZ.toFloat()) < 5.85f) {
                        return true
                    }
                }
            }
        }
        return false
    }

    private fun tree(x: Float,z: Float) {
        box(x,0.9f,z,0.34f,1.8f,0.34f,floatArrayOf(0.38f,0.22f,0.12f,1f))
        box(x,2.1f,z,2.0f,2.2f,2.0f,floatArrayOf(0.12f,0.43f,0.22f,1f))
        box(x,3.0f,z,1.35f,1.4f,1.35f,floatArrayOf(0.17f,0.54f,0.26f,1f))
    }

    private fun drawPerson(x: Float, jump: Float, z: Float, phase: Float, moving: Float) {
        val y = jump
        box(x,0.62f+y,z,0.42f,0.82f,0.34f,floatArrayOf(0.10f,0.28f,0.55f,1f))
        box(x,1.28f+y,z,0.62f,0.66f,0.38f,floatArrayOf(0.10f,0.42f,0.76f,1f))
        box(x,1.78f+y,z,0.46f,0.46f,0.44f,floatArrayOf(0.88f,0.66f,0.49f,1f))
        box(x,2.02f+y,z,0.48f,0.14f,0.46f,floatArrayOf(0.12f,0.13f,0.17f,1f))
        val swing=kotlin.math.sin(phase)*0.28f*moving
        box(x-0.18f,0.20f+y,z+swing,0.20f,0.40f,0.24f,floatArrayOf(0.08f,0.10f,0.16f,1f))
        box(x+0.18f,0.20f+y,z-swing,0.20f,0.40f,0.24f,floatArrayOf(0.08f,0.10f,0.16f,1f))
        box(x-0.42f,1.28f+y,z-swing*0.8f,0.18f,0.52f,0.20f,floatArrayOf(0.84f,0.61f,0.45f,1f))
        box(x+0.42f,1.28f+y,z+swing*0.8f,0.18f,0.52f,0.20f,floatArrayOf(0.84f,0.61f,0.45f,1f))
    }

    private fun drawCar(x: Float,y: Float,z: Float) {
        // Detailed compact sedan: body, cabin, bumpers, glass, grille and lights.
        box(x,0.52f+y,z,2.12f,0.76f,3.75f,floatArrayOf(0.78f,0.10f,0.10f,1f))
        box(x,1.05f+y,z+0.12f,1.62f,0.82f,2.05f,floatArrayOf(0.08f,0.23f,0.32f,1f))
        box(x,1.48f+y,z+0.12f,1.42f,0.10f,1.72f,floatArrayOf(0.72f,0.80f,0.82f,1f))
        box(x,0.34f+y,z-1.94f,2.0f,0.22f,0.22f,floatArrayOf(0.24f,0.26f,0.28f,1f))
        box(x,0.34f+y,z+1.94f,2.0f,0.22f,0.22f,floatArrayOf(0.24f,0.26f,0.28f,1f))
        box(x,0.62f+y,z-1.91f,0.78f,0.25f,0.08f,floatArrayOf(0.14f,0.16f,0.18f,1f))
        box(x-0.72f,0.70f+y,z-1.91f,0.38f,0.22f,0.08f,floatArrayOf(1f,0.88f,0.55f,1f))
        box(x+0.72f,0.70f+y,z-1.91f,0.38f,0.22f,0.08f,floatArrayOf(1f,0.88f,0.55f,1f))
        box(x-0.72f,0.68f+y,z+1.91f,0.34f,0.24f,0.08f,floatArrayOf(0.85f,0.05f,0.04f,1f))
        box(x+0.72f,0.68f+y,z+1.91f,0.34f,0.24f,0.08f,floatArrayOf(0.85f,0.05f,0.04f,1f))
        for (wx in listOf(-1f,1f)) for (wz in listOf(-0.95f,1.05f)) {
            box(x+wx*1.02f,0.38f+y,z+wz,0.30f,0.62f,0.68f,floatArrayOf(0.045f,0.05f,0.06f,1f))
            box(x+wx*1.18f,0.38f+y,z+wz,0.08f,0.28f,0.30f,floatArrayOf(0.48f,0.51f,0.53f,1f))
        }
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
        // Circular minimap with clipped street grid and player marker.
        val mapPath=android.graphics.Path().apply { addCircle(112f,105f,82f,android.graphics.Path.Direction.CW) }
        c.save(); c.clipPath(mapPath)
        p.color=android.graphics.Color.rgb(28,55,59);c.drawRect(28f,21f,196f,189f,p)
        p.color=android.graphics.Color.rgb(67,112,83);c.drawRect(32f,25f,192f,185f,p)
        p.color=android.graphics.Color.rgb(54,65,72)
        c.drawRect(106f,34f,118f,180f,p)
        c.drawRect(35f,99f,189f,111f,p)
        c.drawRect(48f,34f,57f,180f,p);c.drawRect(167f,34f,176f,180f,p)
        c.drawRect(35f,65f,189f,73f,p);c.drawRect(35f,137f,189f,145f,p)
        p.color=android.graphics.Color.rgb(225,204,137);p.strokeWidth=1.5f
        c.drawLine(112f,36f,112f,178f,p);c.drawLine(36f,105f,188f,105f,p)
        p.color=android.graphics.Color.rgb(211,190,157)
        for (bx in listOf(62f,80f,132f,150f)) for (by in listOf(43f,78f,118f,151f)) {
            c.drawRoundRect(bx,by,bx+13f,by+10f,2f,2f,p)
        }
        p.color=android.graphics.Color.rgb(111,184,207)
        c.drawCircle(56f,55f,3f,p);c.drawCircle(178f,55f,3f,p);c.drawCircle(56f,163f,3f,p);c.drawCircle(178f,163f,3f,p)
        // Player position is clamped to the visible district map.
        p.color=android.graphics.Color.argb(110,0,0,0);c.drawCircle(112f,105f,9f,p)
        p.color=cyan;c.drawCircle((112f+world.playerX*0.85f).coerceIn(39f,185f),(105f-world.playerZ*0.55f).coerceIn(39f,175f),5.5f,p)
        p.color=android.graphics.Color.WHITE;p.style=android.graphics.Paint.Style.STROKE;p.strokeWidth=1.5f
        c.drawCircle((112f+world.playerX*0.85f).coerceIn(39f,185f),(105f-world.playerZ*0.55f).coerceIn(39f,175f),9f,p);p.style=android.graphics.Paint.Style.FILL
        c.restore()
        p.color=cyan;p.style=android.graphics.Paint.Style.STROKE;p.strokeWidth=3f;c.drawCircle(112f,105f,82f,p);p.style=android.graphics.Paint.Style.FILL
        text(c,"КАРТА",84f,198f,10f,cyan)
        panel(c,w-270f,22f,w-22f,92f)
        text(c,"$  12 500",w-245f,62f,24f,android.graphics.Color.rgb(132,244,190))
        text(c,"HP  100     LVL  01",w-245f,82f,11f)
        text(c,if(world.inCar) "В АВТОМОБИЛЕ" else "SUNSET BAY  •  12:45",w/2-85f,36f,13f,android.graphics.Color.WHITE)

        val jx=112f; val jy=h-116f
        p.color=android.graphics.Color.argb(95,5,12,22);c.drawCircle(jx,jy,76f,p)
        p.color=android.graphics.Color.argb(170,cyan shr 16 and 255,cyan shr 8 and 255,cyan and 255);c.drawCircle(jx+joyX*42f,jy+joyY*42f,31f,p)
        p.color=android.graphics.Color.argb(110,255,255,255);p.style=android.graphics.Paint.Style.STROKE;p.strokeWidth=2f;c.drawCircle(jx,jy,76f,p);p.style=android.graphics.Paint.Style.FILL
        button(c,w-104f,h-112f,54f,"↑",cyan)
        button(c,w-232f,h-112f,48f,if(world.running) "RUN" else "WALK",android.graphics.Color.rgb(255,177,82))
        if (world.canUseVehicle()) {
            vehicleButton(c,w-112f,h-250f,android.graphics.Color.rgb(42,158,210))
            text(c,if(world.inCar) "ВЫЙТИ" else "СЕСТЬ",w-151f,h-190f,10f)
        }
        text(c,"ПРЫЖОК",w-145f,h-35f,11f)
        text(c,if(world.running) "БЕГ ВКЛ" else "БЕГ",w-262f,h-48f,11f)
    }
    private fun vehicleButton(c: android.graphics.Canvas,x: Float,y: Float,color: Int) {
        p.color=android.graphics.Color.argb(190,5,16,29)
        c.drawCircle(x,y,51f,p)
        p.color=color
        c.drawCircle(x,y,44f,p)
        // Car pictogram with body, cabin, windows and wheels.
        p.color=android.graphics.Color.WHITE
        c.drawRoundRect(x-25f,y-9f,x+25f,y+14f,7f,7f,p)
        c.drawRoundRect(x-15f,y-23f,x+15f,y-5f,6f,6f,p)
        p.color=android.graphics.Color.rgb(45,105,130)
        c.drawRoundRect(x-11f,y-19f,x-1f,y-8f,2f,2f,p)
        c.drawRoundRect(x+2f,y-19f,x+11f,y-8f,2f,2f,p)
        p.color=android.graphics.Color.rgb(18,28,38)
        c.drawCircle(x-15f,y+13f,6f,p)
        c.drawCircle(x+15f,y+13f,6f,p)
        p.color=android.graphics.Color.WHITE
        c.drawCircle(x-15f,y+13f,2.5f,p)
        c.drawCircle(x+15f,y+13f,2.5f,p)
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
                if(x in 20f..204f && y in 20f..194f) { showMapMenu(); return true }
                if(x<w*0.38f && y>h*0.48f) { activePointer=e.getPointerId(i); updateJoy(x,y); return true }
                if(x>w-165f && y>h-190f) { world.jumping=true; postDelayed({world.jumping=false},180); return true }
                if(x>w-165f && y>h-310f && y<h-190f) { world.toggleVehicle(); invalidate(); return true }
                if(x>w-300f && x<w-165f && y>h-190f) { world.running=!world.running; invalidate(); return true }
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
    private fun showMapMenu() {
        AlertDialog.Builder(context)
            .setTitle("SUNSET BAY • МЕНЮ КАРТЫ")
            .setItems(arrayOf("Открыть большую карту", "Настройки графики", "Вопрос разработчику")) { _, which ->
                when (which) {
                    0 -> showLargeMap()
                    1 -> showGraphicsSettings()
                    2 -> showDeveloperQuestion()
                }
            }
            .setNegativeButton("Закрыть", null)
            .show()
    }

    private fun showLargeMap() {
        val mapView = object : View(context) {
            init { minimumWidth = 640; minimumHeight = 420 }
            private val paint = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG)
            override fun onDraw(canvas: android.graphics.Canvas) {
                super.onDraw(canvas)
                val w=width.toFloat(); val h=height.toFloat()
                paint.color=android.graphics.Color.rgb(35,76,57);canvas.drawRect(0f,0f,w,h,paint)
                paint.color=android.graphics.Color.rgb(57,67,75)
                canvas.drawRect(w*0.46f,0f,w*0.54f,h,paint)
                canvas.drawRect(0f,h*0.47f,w,h*0.53f,paint)
                for (x in listOf(0.20f,0.32f,0.68f,0.80f)) canvas.drawRect(w*x-8f,0f,w*x+8f,h,paint)
                for (y in listOf(0.20f,0.34f,0.66f,0.80f)) canvas.drawRect(0f,h*y-7f,w,h*y+7f,paint)
                paint.color=android.graphics.Color.rgb(205,190,157)
                for (x in listOf(0.12f,0.25f,0.37f,0.62f,0.75f,0.88f))
                    for (y in listOf(0.12f,0.27f,0.39f,0.61f,0.73f,0.88f))
                        canvas.drawRoundRect(w*x-16f,h*y-11f,w*x+16f,h*y+11f,4f,4f,paint)
                paint.color=cyan
                canvas.drawCircle((w*(0.5f+world.playerX/150f)).coerceIn(10f,w-10f),(h*(0.5f-world.playerZ/200f)).coerceIn(10f,h-10f),9f,paint)
                paint.color=android.graphics.Color.WHITE;paint.textSize=22f
                canvas.drawText("SUNSET BAY",18f,30f,paint)
            }
        }
        AlertDialog.Builder(context).setTitle("Карта Sunset Bay")
            .setView(mapView).setPositiveButton("Готово", null).show()
    }

    private fun showGraphicsSettings() {
        val options = arrayOf("Низкая — для слабых телефонов", "Средняя — баланс", "Высокая — больше деталей")
        AlertDialog.Builder(context).setTitle("Настройки графики")
            .setSingleChoiceItems(options, world.graphicsQuality) { dialog, which ->
                world.graphicsQuality = which
                invalidate()
                dialog.dismiss()
                android.widget.Toast.makeText(context, "Графика: ${options[which].substringBefore(" —")}", android.widget.Toast.LENGTH_SHORT).show()
            }
            .setNegativeButton("Закрыть", null).show()
    }

    private fun showDeveloperQuestion() {
        val input = EditText(context).apply {
            hint = "Напиши вопрос или предложение..."
            minLines = 3
            maxLines = 5
            inputType = android.text.InputType.TYPE_CLASS_TEXT or android.text.InputType.TYPE_TEXT_FLAG_MULTI_LINE
        }
        AlertDialog.Builder(context).setTitle("Вопрос разработчику")
            .setMessage("Напиши сообщение и выбери приложение, через которое его отправить.")
            .setView(input)
            .setPositiveButton("Поделиться") { _, _ ->
                val message = input.text.toString().trim()
                if (message.isNotEmpty()) {
                    val send = Intent(Intent.ACTION_SEND).apply {
                        type = "text/plain"
                        putExtra(Intent.EXTRA_SUBJECT, "FROST DISTRICT — вопрос разработчику")
                        putExtra(Intent.EXTRA_TEXT, message)
                    }
                    context.startActivity(Intent.createChooser(send, "Отправить вопрос"))
                } else {
                    android.widget.Toast.makeText(context, "Сначала напиши вопрос", android.widget.Toast.LENGTH_SHORT).show()
                }
            }
            .setNegativeButton("Отмена", null).show()
    }

    private fun updateJoy(x: Float,y: Float) {
        val dx=x-112f; val dy=y-(height-116f); val len=sqrt(dx*dx+dy*dy).coerceAtLeast(1f)
        joyX=(dx/len).coerceIn(-1f,1f)*(len/76f).coerceAtMost(1f)
        joyY=(dy/len).coerceIn(-1f,1f)*(len/76f).coerceAtMost(1f)
        world.moveX=joyX;world.moveY=joyY;invalidate()
    }
}
