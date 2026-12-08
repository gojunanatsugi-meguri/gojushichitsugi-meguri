package jp.ac.oit.gojushichitsugi_meguri

import android.app.Activity
import android.os.Bundle
import android.widget.TextView

class HealthPermissionsActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        title = "歩数の利用について"
        setContentView(TextView(this).apply {
            val padding = (24 * resources.displayMetrics.density).toInt()
            setPadding(padding, padding, padding, padding)
            textSize = 18f
            text = "五十七次めぐりは、ヘルスコネクトの歩数を読み取り、今日の歩数と利用開始からの歩行距離を表示します。累計距離に応じて位と宿場印の色が変わります。歩数の読み取り許可はヘルスコネクトの設定で変更できます。"
        })
    }
}
