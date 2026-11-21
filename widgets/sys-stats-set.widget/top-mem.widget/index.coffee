###
メモリ使用量(RSS)の高い上位プロセスを表示。
- 縦並び5件で、プロセス名が長くても見切れにくい
- メモリ使用量の横棒で相対比較
- 全体メモリに対する割合(%)も併記
- 使用量に応じてバーの色が変化

注意: RSS は物理メモリ常駐分のみ。圧縮メモリは含まれない。
###

command: "ps axo \"rss,pid,%mem,ucomm\" | sort -nr | head -n 5 | awk '{printf \"%s|%s|%s|%s\\n\", $1, $2, $3, $4}'; sysctl -n hw.memsize_usable hw.memsize"

refreshFrequency: 5000

style: """
  // 配置
  widget-align = left

  // 表示位置
  top 379px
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

  .header
    display: flex
    font-size: 9px
    font-weight: bold
    color: rgba(#fff, .6)
    padding: 0 4px 4px 4px
    border-bottom: 1px solid rgba(#fff, .15)

  .header .col-name { flex: 1 }
  .header .col-mem  { width: 70px; text-align: right }
  .header .col-pct  { width: 50px; text-align: right }
  .header .col-pid  { width: 56px; text-align: right }

  .process
    position: relative
    padding: 4px 4px 4px 4px
    margin: 2px 0
    border-radius: 3px
    overflow: hidden

  .process .bg-bar
    position: absolute
    top: 0
    left: 0
    height: 100%
    z-index: 0
    transition: width .3s ease, background-color .3s

  .process .row
    display: flex
    align-items: center
    position: relative
    z-index: 1

  .process .name
    flex: 1
    font-size: 12px
    font-weight: 300
    overflow: hidden
    text-overflow: ellipsis
    white-space: nowrap
    padding-right: 6px
    text-shadow: 0 1px 1px rgba(#000, .8)

  .process .mem
    width: 70px
    text-align: right
    font-size: 13px
    font-weight: 400
    text-shadow: 0 1px 1px rgba(#000, .8)

  .process .pct
    width: 50px
    text-align: right
    font-size: 11px
    font-weight: 300
    color: rgba(#fff, .75)
    text-shadow: 0 1px 1px rgba(#000, .8)

  .process .pid
    width: 56px
    text-align: right
    font-size: 10px
    font-weight: normal
    color: rgba(#fff, .55)
    text-shadow: 0 1px 1px rgba(#000, .8)
"""


render: -> """
  <div class="container">
    <div class="widget-title">メモリ使用量 - 上位プロセス</div>
    <div class="header">
      <span class="col-name">プロセス名</span>
      <span class="col-mem">RSS</span>
      <span class="col-pct">%</span>
      <span class="col-pid">PID</span>
    </div>
    <div class="process-list"></div>
  </div>
"""


update: (output, domEl) ->

  lines = output.trim().split('\n').filter (l) -> l.length > 0

  # 末尾2行は sysctl の出力（hw.memsize_usable, hw.memsize）
  # それより前の行が ps の結果
  totalBytes = 0
  processLines = []
  for line in lines
    if /^\d+$/.test(line)
      # 数値だけの行 → sysctl 出力
      val = parseInt(line, 10)
      totalBytes = val if val > totalBytes  # usable と memsize のうち大きい方を一旦保持
    else if line.indexOf('|') >= 0
      processLines.push line

  # usable を優先したいので、最初に出てきた数値（usable）で上書き
  # → 上のロジックだと memsize の方が大きくなるので調整
  sysctlLines = lines.filter (l) -> /^\d+$/.test(l)
  if sysctlLines.length >= 1
    totalBytes = parseInt(sysctlLines[0], 10)  # hw.memsize_usable が先

  $list = $(domEl).find('.process-list')
  $list.empty()

  # ps の結果をパース
  parsed = []
  maxRssMB = 0.1
  for line in processLines
    [rssKB, pid, memPct, name] = line.split('|')
    rssMB = parseFloat(rssKB) / 1024
    pctNum = parseFloat(memPct)
    parsed.push { pid, rssMB, pctNum, name }
    maxRssMB = rssMB if rssMB > maxRssMB

  # サイズ表記の整形
  formatSize = (mb) ->
    if mb >= 1024
      "#{(mb / 1024).toFixed(2)} GB"
    else
      "#{mb.toFixed(0)} MB"

  # 使用量に応じた色（全体メモリ比で判定）
  totalGB = totalBytes / 1024 / 1024 / 1024
  colorFor = (rssMB) ->
    rssGB = rssMB / 1024
    ratio = if totalGB > 0 then rssGB / totalGB else 0
    if ratio < 0.05      then "rgba(0, 200, 100, 0.35)"   # 緑：5%未満
    else if ratio < 0.15 then "rgba(255, 200, 0, 0.40)"   # 黄：5-15%
    else if ratio < 0.30 then "rgba(255, 130, 0, 0.45)"   # 橙：15-30%
    else                      "rgba(220, 40, 0, 0.55)"    # 赤：30%以上

  # バー幅は最大プロセスを100%として正規化
  for p in parsed
    barWidth = (p.rssMB / maxRssMB * 100).toFixed(1)
    barColor = colorFor(p.rssMB)

    html = """
      <div class="process">
        <div class="bg-bar" style="width: #{barWidth}%; background: #{barColor};"></div>
        <div class="row">
          <span class="name" title="#{p.name}">#{p.name}</span>
          <span class="mem">#{formatSize(p.rssMB)}</span>
          <span class="pct">#{p.pctNum.toFixed(1)}%</span>
          <span class="pid">#{p.pid}</span>
        </div>
      </div>
    """
    $list.append(html)
