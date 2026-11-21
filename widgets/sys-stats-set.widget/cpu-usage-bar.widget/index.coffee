###
top コマンドで瞬間CPU使用率を取得し、user/system/idle の内訳とロードアベレージを表示。
負荷に応じて色が変化（緑→黄→赤）。
###

command: "top -l 1 -n 0 | grep -E '^(CPU|Load)'; sysctl -n hw.ncpu hw.physicalcpu"

refreshFrequency: 2000

style: """
  // 配置
  widget-align = left

  // 表示位置
  top 15px
  right 15px

  // 全体スタイル
  color #fff
  font-family Helvetica Neue, Hiragino Sans, sans-serif
  width 420px
  background rgba(#000, .5)
  padding 5px 5px 15px 5px
  border-radius 5px

  bar-height = 6px

  .container
    text-align: widget-align
    position: relative

  .widget-title
    text-align: widget-align
    font-size 10px
    font-weight 400
    padding-bottom 4px

  .stats-container
    margin-bottom 5px
    border-collapse collapse
    width: 100%

  td
    font-size: 13px
    font-weight: 300
    color: rgba(#fff, .9)
    text-shadow: 0 1px 0px rgba(#000, .7)
    text-align: widget-align
    padding-right: 4px

  .label
    font-size 9px
    font-weight bold
    color: rgba(#fff, .8)

  .bar-container
    width: 100%
    height: bar-height
    border-radius: bar-height
    background: rgba(#fff, .3)
    position: absolute
    overflow: hidden
    margin-top: 2px

  .bar
    height: bar-height
    float: widget-align
    transition: width .2s ease-in-out, background-color .3s

  .bar-user   { background: rgba(#fc0, .8) }
  .bar-system { background: rgba(#c00, .7) }

  .load-row
    margin-top: 14px
    font-size: 11px
    color: rgba(#fff, .85)

  .load-row .load-label
    font-size 9px
    font-weight bold
    color: rgba(#fff, .6)
    margin-right: 4px

  .load-row .load-value
    margin-right: 10px
    font-weight: 300
"""


render: -> """
  <div class="container">
    <div class="widget-title">CPU使用率</div>
    <table class="stats-container">
      <tr>
        <td><span class="user-val"></span></td>
        <td><span class="system-val"></span></td>
        <td><span class="idle-val"></span></td>
        <td><span class="total-val"></span></td>
      </tr>
      <tr>
        <td class="label">ユーザ</td>
        <td class="label">システム</td>
        <td class="label">アイドル</td>
        <td class="label">合計</td>
      </tr>
    </table>
    <div class="bar-container">
      <div class="bar bar-system"></div>
      <div class="bar bar-user"></div>
    </div>
    <div class="load-row">
      <span class="load-label">負荷</span>
      <span class="load-value load-1m"></span>
      <span class="load-value load-5m"></span>
      <span class="load-value load-15m"></span>
      <span class="load-label">コア</span>
      <span class="load-value cores-info"></span>
    </div>
  </div>
"""


update: (output, domEl) ->

  # top の出力例:
  #   CPU usage: 12.5% user, 6.25% sys, 81.25% idle
  #   Load Avg: 2.34, 2.10, 1.85
  cpuMatch = output.match(/CPU usage:\s+([\d.]+)%\s+user,\s+([\d.]+)%\s+sys,\s+([\d.]+)%\s+idle/)
  loadMatch = output.match(/Load Avg:\s+([\d.]+),\s+([\d.]+),\s+([\d.]+)/)

  # コア数（論理 / 物理）
  # sysctl -n の出力は数値が改行区切りで2つ
  coreLines = output.match(/^\d+$/gm) || []
  logicalCores  = if coreLines[0] then parseInt(coreLines[0], 10) else 1
  physicalCores = if coreLines[1] then parseInt(coreLines[1], 10) else logicalCores

  if cpuMatch
    userPct   = parseFloat(cpuMatch[1])
    systemPct = parseFloat(cpuMatch[2])
    idlePct   = parseFloat(cpuMatch[3])
    totalPct  = userPct + systemPct

    # 数値表示
    fmt = (n) -> "#{n.toFixed(1)}%"
    $(domEl).find(".user-val").text   fmt(userPct)
    $(domEl).find(".system-val").text fmt(systemPct)
    $(domEl).find(".idle-val").text   fmt(idlePct)
    $(domEl).find(".total-val").text  fmt(totalPct)

    # バー幅（ユーザとシステムを積み上げ）
    $(domEl).find(".bar-system").css "width", "#{systemPct}%"
    $(domEl).find(".bar-user").css   "width", "#{userPct}%"

    # 負荷に応じた色変化
    # ～30%: 緑寄り、30～70%: 黄、70%～: 赤強調
    color =
      if totalPct < 30
        "rgba(0, 200, 100, 0.7)"
      else if totalPct < 70
        "rgba(255, 200, 0, 0.8)"
      else
        "rgba(220, 40, 0, 0.85)"
    $(domEl).find(".bar-user").css "background", color

  if loadMatch
    load1  = parseFloat(loadMatch[1])
    load5  = parseFloat(loadMatch[2])
    load15 = parseFloat(loadMatch[3])

    # ロードアベレージ表示（コア数と比較した状態を色で示す）
    formatLoad = (val, cores) ->
      ratio = val / cores
      cls =
        if ratio < 0.7 then "ok"
        else if ratio < 1.0 then "warn"
        else "high"
      color =
        if cls == "ok" then "rgba(255,255,255,.85)"
        else if cls == "warn" then "rgba(255,200,0,.95)"
        else "rgba(255,80,40,.95)"
      "<span style=\"color:#{color}\">#{val.toFixed(2)}</span>"

    $(domEl).find(".load-1m").html  formatLoad(load1,  logicalCores)
    $(domEl).find(".load-5m").html  formatLoad(load5,  logicalCores)
    $(domEl).find(".load-15m").html formatLoad(load15, logicalCores)

  # コア情報
  $(domEl).find(".cores-info").text "#{logicalCores}（物理#{physicalCores}）"
