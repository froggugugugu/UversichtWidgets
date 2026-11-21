###
CPU使用率の高い上位プロセスを表示。
- 縦並び5件で、プロセス名が長くても見切れにくい
- CPU使用率の横棒で相対比較
- メモリ使用率も併記
- 負荷に応じてバーの色が変化
###

command: "ps axro \"pid, %cpu, %mem, ucomm\" | awk 'FNR>1' | head -n 5 | awk '{ printf \"%s|%s|%s|%s\\n\", $1, $2, $3, $4 }'"

refreshFrequency: 2000

style: """
  // 配置
  widget-align = left

  // 表示位置
  top 197px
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
  .header .col-cpu  { width: 60px; text-align: right }
  .header .col-mem  { width: 50px; text-align: right }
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

  .process .cpu
    width: 60px
    text-align: right
    font-size: 13px
    font-weight: 400
    text-shadow: 0 1px 1px rgba(#000, .8)

  .process .mem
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
    <div class="widget-title">CPU使用率 - 上位プロセス</div>
    <div class="header">
      <span class="col-name">プロセス名</span>
      <span class="col-cpu">CPU</span>
      <span class="col-mem">MEM</span>
      <span class="col-pid">PID</span>
    </div>
    <div class="process-list"></div>
  </div>
"""


update: (output, domEl) ->

  lines = output.trim().split('\n').filter (l) -> l.length > 0
  $list = $(domEl).find('.process-list')
  $list.empty()

  # CPU使用率の最大値を取得（バー幅の正規化に使用）
  maxCpu = 0.1   # ゼロ除算回避
  parsed = []
  for line in lines
    [pid, cpu, mem, name] = line.split('|')
    cpuNum = parseFloat(cpu)
    memNum = parseFloat(mem)
    parsed.push { pid, cpu: cpuNum, mem: memNum, name }
    maxCpu = cpuNum if cpuNum > maxCpu

  # 負荷度合いに応じた色
  colorFor = (cpu) ->
    if cpu < 10      then "rgba(0, 200, 100, 0.35)"     # 緑：低負荷
    else if cpu < 30 then "rgba(255, 200, 0, 0.40)"     # 黄：中負荷
    else if cpu < 70 then "rgba(255, 130, 0, 0.45)"     # 橙：高負荷
    else                  "rgba(220, 40, 0, 0.55)"      # 赤：危険域

  # CPUバーの幅は最大値で正規化（最大プロセスが100%表示になる）
  for p in parsed
    barWidth = (p.cpu / maxCpu * 100).toFixed(1)
    barColor = colorFor(p.cpu)

    html = """
      <div class="process">
        <div class="bg-bar" style="width: #{barWidth}%; background: #{barColor};"></div>
        <div class="row">
          <span class="name" title="#{p.name}">#{p.name}</span>
          <span class="cpu">#{p.cpu.toFixed(1)}%</span>
          <span class="mem">#{p.mem.toFixed(1)}%</span>
          <span class="pid">#{p.pid}</span>
        </div>
      </div>
    """
    $list.append(html)
