package app.toque.ui

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.view.View

/** Drapeau dessiné (français ou britannique) : ne dépend pas des émojis, absents ou incomplets sur Android 6. */
class Flag(context: Context, var code: String) : View(context) {
    private val p = Paint(Paint.ANTI_ALIAS_FLAG)
    private val clip = Path()

    override fun onDraw(cv: Canvas) {
        val w = width.toFloat(); val h = height.toFloat()
        clip.reset(); clip.addRoundRect(RectF(0f, 0f, w, h), h * 0.14f, h * 0.14f, Path.Direction.CW)
        cv.save(); cv.clipPath(clip)
        p.style = Paint.Style.FILL
        if (code == "en") uk(cv, w, h) else {
            p.color = 0xFF0055A4.toInt(); cv.drawRect(0f, 0f, w / 3, h, p)
            p.color = 0xFFFFFFFF.toInt(); cv.drawRect(w / 3, 0f, 2 * w / 3, h, p)
            p.color = 0xFFEF4135.toInt(); cv.drawRect(2 * w / 3, 0f, w, h, p)
        }
        cv.restore()
    }

    private fun uk(cv: Canvas, w: Float, h: Float) {
        p.color = 0xFF012169.toInt(); cv.drawRect(0f, 0f, w, h, p)
        p.style = Paint.Style.STROKE
        p.color = 0xFFFFFFFF.toInt(); p.strokeWidth = h * 0.2f
        cv.drawLine(0f, 0f, w, h, p); cv.drawLine(w, 0f, 0f, h, p)
        p.color = 0xFFC8102E.toInt(); p.strokeWidth = h * 0.08f
        cv.drawLine(0f, 0f, w, h, p); cv.drawLine(w, 0f, 0f, h, p)
        p.color = 0xFFFFFFFF.toInt(); p.strokeWidth = h * 0.33f
        cv.drawLine(w / 2, 0f, w / 2, h, p); cv.drawLine(0f, h / 2, w, h / 2, p)
        p.color = 0xFFC8102E.toInt(); p.strokeWidth = h * 0.2f
        cv.drawLine(w / 2, 0f, w / 2, h, p); cv.drawLine(0f, h / 2, w, h / 2, p)
        p.style = Paint.Style.FILL
    }
}
