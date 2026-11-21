###
ネットワーク使用量（Up/Down）をリアルタイム表示。
- netstat -ib で累積バイト数を取得し、前回値との差分から速度を計算
- 過去30秒のミニ時系列グラフ（スパークライン）
- ループバック以外の全インターフェースを合算
- 単位は自動切替（B/s, KB/s, MB/s）
###

command: "netstat -ibn | awk 'NR==1 || $1 !~ /^lo/' | awk 'NR>1 {if (!seen[$1]++) {ibytes+=$7; obytes+=$10}} END {print ibytes\"|\"obytes}'"

refreshFrequency: 1000

style: """
  // 配置
  widget-align = left

  // 表示位置（4つ目のウィジェットの下を想定）
  top 561px
  right 15px

  // 全体スタイル
  color #fff
  font-family Helvetica Neue, Hiragino Sans, sans-serif
  width 420px
  background rgba(#000, .5)
  padding 5px 5px 10px 5px
  border-radius 5px

  .container
    text-align: widget-align
    position: relative

  .widget-title
    text-align: widget-align
    font-size 10px
    font-weight 400
    padding-bottom 6px

  .stats-row
    display: flex
    justify-content: space-between
    margin-bottom: 6px

  .stat
    flex: 1
    padding: 2px 4px

  .stat .label
    font-size: 9px
    font-weight: bold
    color: rgba(#fff, .7)
    margin-bottom: 2px

  .stat .value
    font-size: 16px
    font-weight: 300
    text-shadow: 0 1px 1px rgba(#000, .8)

  .stat.down .arrow
    color: rgba(0, 200, 255, .9)
    margin-right: 4px
  .stat.up .arrow
    color: rgba(255, 180, 0, .9)
    margin-right: 4px

  .stat.down .value-num
    color: rgba(180, 230, 255, 1)
  .stat.up .value-num
    color: rgba(255, 220, 150, 1)

  .stat .total
    font-size: 9px
    color: rgba(#fff, .5)
    margin-left: 4px

  .graph-container
    position: relative
    width: 100%
    height: 50px
    background: rgba(#fff, .05)
    border-radius: 3px
    overflow: hidden

  .graph-svg
    width: 100%
    height: 100%
    display: block
"""


render: -> """
  <div class="container">
    <div class="widget-title">ネットワーク</div>
    <div class="stats-row">
      <div class="stat down">
        <div class="label">↓ ダウンロード</div>
        <div class="value">
          <span class="value-num down-speed">0</span>
          <span class="total">累計 <span class="down-total">0</span></span>
        </div>
      </div>
      <div class="stat up">
        <div class="label">↑ アップロード</div>
        <div class="value">
          <span class="value-num up-speed">0</span>
          <span class="total">累計 <span class="up-total">0</span></span>
        </div>
      </div>
    </div>
    <div class="graph-container">
      <svg class="graph-svg" preserveAspectRatio="none" viewBox="0 0 300 50">
        <path class="down-path" fill="rgba(0,200,255,.25)" stroke="rgba(0,200,255,.9)" stroke-width="1" d=""></path>
        <path class="up-path" fill="rgba(255,180,0,.25)" stroke="rgba(255,180,0,.9)" stroke-width="1" d=""></path>
      </svg>
    </div>
  </div>
"""


update: (output, domEl) ->

  # 履歴の保持件数（30秒分）
  HISTORY_SIZE = 30

  # 出力例: "1234567890|9876543210"
  parts = output.trim().split('|')
  return unless parts.length == 2

  ibytes = parseInt(parts[0], 10)
  obytes = parseInt(parts[1], 10)
  return if isNaN(ibytes) or isNaN(obytes)

  now = Date.now()

  # 前回値を domEl に保存（getAttribute/setAttribute で永続化）
  $el = $(domEl)
  prevIn   = parseFloat($el.attr('data-prev-in')   or 'NaN')
  prevOut  = parseFloat($el.attr('data-prev-out')  or 'NaN')
  prevTime = parseFloat($el.attr('data-prev-time') or 'NaN')

  # 履歴（カンマ区切り文字列で保存）
  parseHistory = (str) ->
    return [] unless str
    str.split(',').map (v) -> parseFloat(v) or 0

  inHistory  = parseHistory($el.attr('data-history-in'))
  outHistory = parseHistory($el.attr('data-history-out'))

  # 速度計算（B/s）
  inSpeed = 0
  outSpeed = 0
  if not isNaN(prevIn) and not isNaN(prevTime)
    elapsed = (now - prevTime) / 1000  # 秒
    if elapsed > 0
      diffIn  = ibytes - prevIn
      diffOut = obytes - prevOut
      # 負値（カウンタリセット等）はゼロ扱い
      inSpeed  = if diffIn  >= 0 then diffIn  / elapsed else 0
      outSpeed = if diffOut >= 0 then diffOut / elapsed else 0

  # 履歴に追加
  inHistory.push(inSpeed)
  outHistory.push(outSpeed)
  inHistory  = inHistory.slice(-HISTORY_SIZE)
  outHistory = outHistory.slice(-HISTORY_SIZE)

  # 値を保存
  $el.attr('data-prev-in',   ibytes)
  $el.attr('data-prev-out',  obytes)
  $el.attr('data-prev-time', now)
  $el.attr('data-history-in',  inHistory.join(','))
  $el.attr('data-history-out', outHistory.join(','))

  # サイズ表記の整形
  formatSpeed = (bytesPerSec) ->
    kb = bytesPerSec / 1024
    if kb >= 1024
      "#{(kb / 1024).toFixed(2)} MB/s"
    else if kb >= 1
      "#{kb.toFixed(1)} KB/s"
    else
      "#{bytesPerSec.toFixed(0)} B/s"

  formatTotal = (bytes) ->
    gb = bytes / 1024 / 1024 / 1024
    if gb >= 1
      "#{gb.toFixed(2)} GB"
    else
      mb = bytes / 1024 / 1024
      "#{mb.toFixed(0)} MB"

  # 数値更新
  $el.find('.down-speed').text formatSpeed(inSpeed)
  $el.find('.up-speed').text   formatSpeed(outSpeed)
  $el.find('.down-total').text formatTotal(ibytes)
  $el.find('.up-total').text   formatTotal(obytes)

  # スパークライン描画
  drawPath = (history, baseline) ->
    return "" if history.length < 2

    # SVG viewBox は 300x50
    width  = 300
    height = 50

    # スケーリング: 履歴の最大値（最低でも10KB/sを下限に）
    maxVal = Math.max(history..., 10 * 1024)

    points = history.map (val, i) ->
      x = (i / (HISTORY_SIZE - 1)) * width
      y = height - (val / maxVal * height * 0.95)
      "#{x.toFixed(1)},#{y.toFixed(1)}"

    # 履歴が少ない時は左側を埋める
    if history.length < HISTORY_SIZE
      offset = HISTORY_SIZE - history.length
      points = history.map (val, i) ->
        x = ((i + offset) / (HISTORY_SIZE - 1)) * width
        y = height - (val / maxVal * height * 0.95)
        "#{x.toFixed(1)},#{y.toFixed(1)}"

    # 塗りつぶし用にベースラインまで戻る
    firstX = points[0].split(',')[0]
    lastX  = points[points.length - 1].split(',')[0]
    "M#{firstX},#{height} L" + points.join(' L') + " L#{lastX},#{height} Z"

  $el.find('.down-path').attr 'd', drawPath(inHistory)
  $el.find('.up-path').attr 'd', drawPath(outHistory)
