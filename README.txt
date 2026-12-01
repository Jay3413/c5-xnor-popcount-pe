C5 期末專題｜64 位元二值神經網路 XNOR–Popcount 處理單元

先看三個檔案
  proposal/C5-proposal.pdf      兩頁選題提案
  report/C5-report.pdf          六頁中文技術報告，可編輯來源在同一目錄
  slides/C5-talk.pptx           10 分鐘簡報，附講者備忘稿與 PDF
示範時可直接投影 demo/boundary.png，從 p=32 的 0 追到 p=33 的 1。
記得在繳交版本補上課程要求的姓名、學號及分工，並確認封面欄位。

設計與操作
  x、w 各 64 位元。1 代表 +1，0 代表 −1。令 p 為相同位元個數，內積 d=2p−64。
  本專題自訂凍結係數 g=3d−6，g≥0 時輸出 1。整數門檻為 p≥33。
  rtl/pe_baseline.v 使用加法鏈及仿射式；rtl/pe_compressor.v 使用 3:2 壓縮樹與門檻。
  asic/pe_registered.v 在上升沿收一筆 x、w，下一個上升沿輸出結果。穩態每拍一筆。
  影像輸入、片外記憶體、訓練與完整推論引擎的成本不屬於此 PE 指標。

先重跑功能驗證
  在解壓後的 C5 目錄中執行。需要 Python 3.10+、Icarus Verilog 12 及 bash。
    bash verify/run.sh
  預期每版 3,088 筆均通過，包括全部 65 種匹配數與 8 通道範例。
  以相同工具及 Python matplotlib 重畫已附的門檻圖：
    bash demo/run.sh
  demo/ 下的兩份 VCD 是 Icarus 實際模擬的結果，可用 GTKWave 開啟。

重跑 ASIC 實驗
  Linux 需求為含 ABC 的 Yosys 0.52、OpenROAD v2.0-17598-ga008522d8、
  OpenSTA 2.6.0（具 read_vcd）、Python 3.10+ 與 Icarus Verilog 12。
  工作目錄保持在 C5。可將 /tmp/c5-sky130hd 換成自己的持久目錄。
    python3 physical/fetch_platform.py /tmp/c5-sky130hd
    export SKY130HD=/tmp/c5-sky130hd LIBERTY=/tmp/c5-sky130hd/sky130hd.lib
    export MASTERS_CDL=/tmp/c5-sky130hd/sky130hd.cdl
    bash physical/map.sh
    bash physical/route.sh
    bash physical/equivalence.sh
    STAGE=routed bash power/run.sh
    python3 power/summarize.py
  功能性 cell 模型由同一 Liberty 產生。活動使用 128 筆輸入與 8 組權重，共 1024 筆。
  模擬先暖機再量測連續工作的 1024 拍。STA 使用繞線後 SPEF、同一 I/O 負載及 TT 角。
  VCD 來自零延遲閘級功能模擬，因此延遲造成的短暫毛刺耗能未建模。
  本實驗針對同一份 20 ns 約束下產生的版圖改變工作頻率，並在每一點檢查 setup。
  1 個 64 維內積按 128 次二值操作換算。吞吐量為 128 / 週期(ns) GOPS。
  能量(pJ/內積)為總功耗(mW) × 週期(ns)。請先檢查該時脈點的裕量。

結果與證據
  physical/results.csv                     面積、線長、setup/hold、估計 Fmax
  physical/build/{baseline,compressor}/     綜合/繞線 netlist、DEF、ODB、SPEF、STA 日誌
  power/summary.csv、power/tradeoff.png     5 個工作週期、時序可行性與 Pareto 圖
  power/build/routed/                       每點的閘級測試及 OpenSTA 功耗原始日誌
  signoff/build/{baseline,compressor}/      GDS、DRC/LVS 資料庫與日誌
  synth/                                    早期純組合比較，面積範圍不同於 physical/
  基準／壓縮樹的標準元件面積為 5916／6421 µm²，兩個區塊外框均為 135×135 µm。
  50 MHz 時為 14.313／14.998 pJ 每內積。5.5 ns 目標的 setup 裕量為 −0.08／+0.17 ns。
  兩項架構改動一起比較，尚未分別估算壓縮樹與門檻折疊各自的效益。

重跑 GDS 與實體檢查
  將 ORFS_FLOW 指向 OpenROAD-flow-scripts 的 flow 目錄。使用的修訂為
  58710a4b342a6f8b3e4b1a87b51def0e2121bcc6。使用 Python KLayout 0.30.14，
  並讓 python 命令指向該 Python 3 環境。先執行上方的實體設計流程。
    bash signoff/checks.sh baseline
    bash signoff/checks.sh compressor
  預設規則檢查 BEOL 與 off-grid。LVS 比對 GDS 電晶體萃取與繞線頂層加元件庫 CDL。
  補充開啟 FEOL、BEOL 與 OFFGRID，兩版均為 0 個標記。詳見 signoff/summary.csv。所有實驗均使用教學開源工具流程。
