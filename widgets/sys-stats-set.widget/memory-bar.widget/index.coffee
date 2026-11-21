command: "memory_pressure; sysctl hw.memsize hw.memsize_usable"

refreshFrequency: 2000

style: """
  // バーの高さ
  bar-height = 6px

  // 配置（left or right）
  widget-align = left

  // 表示位置
  top 119px
  right 15px

  // 全体スタイル
  color #fff
  font-family Helvetica Neue, Hiragino Sans, sans-serif
  background rgba(#000, .5)
  padding 5px 5px 15px 5px
  border-radius 5px

  .container
    width: 420px
    text-align: widget-align
    position: relative
    clear: both

  .widget-title
    text-align: widget-align
    font-size 10px
    font-weight 400
    padding-bottom 4px

  .stats-container
    margin-bottom 5px
    border-collapse collapse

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
    letter-spacing: 0
    color: rgba(#fff, .8)

  .bar-container
    width: 100%
    height: bar-height
    border-radius: bar-height
    background: rgba(#fff, .3)
    position: absolute
    overflow: hidden

  .bar
    height: bar-height
    float: widget-align
    transition: width .2s ease-in-out

  .bar-wired      { background: rgba(#c00, .7) }
  .bar-active     { background: rgba(#fc0, .7) }
  .bar-compressed { background: rgba(#0c6, .7) }
  .bar-inactive   { background: rgba(#0bf, .5) }
"""


render: -> """
  <div class="container">
    <div class="widget-title">メモリ使用状況</div>
    <table class="stats-container" width="100%">
      <tr>
        <td><span class="wired"></span></td>
        <td><span class="active"></span></td>
        <td><span class="compressed"></span></td>
        <td><span class="inactive"></span></td>
        <td><span class="free"></span></td>
        <td><span class="used-total"></span></td>
        <td><span class="total"></span></td>
      </tr>
      <tr>
        <td class="label">確保</td>
        <td class="label">使用</td>
        <td class="label">圧縮</td>
        <td class="label">待機</td>
        <td class="label">空き</td>
        <td class="label">使用済</td>
        <td class="label">合計</td>
      </tr>
    </table>
    <div class="bar-container">
      <div class="bar bar-wired"></div>
      <div class="bar bar-active"></div>
      <div class="bar bar-compressed"></div>
      <div class="bar bar-inactive"></div>
    </div>
  </div>
"""


update: (output, domEl) ->

  # ページサイズを memory_pressure 1行目から動的取得
  # Apple Silicon: 16384, Intel Mac: 4096
  pageSizeMatch = output.match(/page size of (\d+)/)
  PAGE_SIZE = if pageSizeMatch then parseInt(pageSizeMatch[1], 10) else 4096

  # ラベルからページ数を抽出（行番号に依存しない）
  findPages = (label) ->
    escaped = label.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')
    regex = new RegExp("#{escaped}\\s*:\\s*(\\d+)")
    m = output.match(regex)
    if m then parseInt(m[1], 10) else 0

  # 物理メモリ：hw.memsize_usable（OS が実際に使える量）を優先
  usableMatch  = output.match(/hw\.memsize_usable[:\s=]+(\d+)/)
  memsizeMatch = output.match(/hw\.memsize[:\s=]+(\d+)/)
  totalBytes =
    if usableMatch then parseInt(usableMatch[1], 10)
    else if memsizeMatch then parseInt(memsizeMatch[1], 10)
    else 0

  # 各カテゴリのページ数を取得
  free       = findPages("Pages free")
  active     = findPages("Pages active")
  inactive   = findPages("Pages inactive")
  wired      = findPages("Pages wired down")
  compressed = findPages("Pages used by compressor")

  # アクティビティモニタの「使用済みメモリ」相当
  # = Wired + Active + Compressed
  usedPages = wired + active + compressed

  # サイズ表記の整形（GB / MB の自動切替）
  formatSize = (bytes) ->
    gb = bytes / 1024 / 1024 / 1024
    if gb >= 1
      "#{gb.toFixed(2)}GB"
    else
      mb = bytes / 1024 / 1024
      "#{mb.toFixed(0)}MB"

  # 数値表示 + バー幅更新
  setStat = (sel, pages) ->
    bytes = pages * PAGE_SIZE
    percent = if totalBytes > 0 then (bytes / totalBytes * 100).toFixed(1) + "%" else "0%"
    $(domEl).find(".#{sel}").text formatSize(bytes)
    $(domEl).find(".bar-#{sel}").css "width", percent

  # バー付きの統計
  setStat 'wired',      wired
  setStat 'active',     active
  setStat 'compressed', compressed
  setStat 'inactive',   inactive

  # 数値のみ表示
  $(domEl).find(".free").text       formatSize(free * PAGE_SIZE)
  $(domEl).find(".used-total").text formatSize(usedPages * PAGE_SIZE)
  $(domEl).find(".total").text      formatSize(totalBytes)
