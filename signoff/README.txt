C5 • 版圖輸出與驗證

build/baseline 與 build/compressor 各含 pe_registered.gds、版圖圖像 layout.png、DRC 標記資料庫 drc.lyrdb 和 LVS 比對資料庫 lvs.lvsdb。這兩個版本的標準元件與上層繞線都已合併進 GDS。檢查使用 KLayout Python 0.30.14、OpenROAD v2.0-17598-ga008522d8 與 SKY130HD 平台。

預設檢查
1. checks.sh 載入最終的 routed.def、技術與元件 LEF，再合併標準元件 GDS。檢查所有使用到的 LEF 元件都有相符的 GDS 幾何。
2. SKY130HD 預設 DRC 開啟 BEOL 與 OFFGRID 群組（含鋁後段製程規則）。兩個版本各得到 0 個標記。該預設組態關閉 FEOL。
3. LVS 從 GDS 萃取，對照最終 OpenROAD 資料庫輸出的頂層 CDL 與原廠標準元件電晶體 CDL。兩個版本的網表均相符。報告保存於 lvs.log 及 lvs.lvsdb。
4. equivalence.sh 使用同一份 Liberty 的數位函數與正反器模型，對照合成後 mapped.v 及佈局繞線後 routed.v。兩版各自的 SAT miter 第 3 步輸出相等檢查均通過，初始管線內容保留為自由變數。時序裕量另以 STA 報告量測。

重跑
工具需求為 Python 3、klayout==0.30.14、OpenROAD，以及 Yosys 0.52。取得 OpenROAD-flow-scripts 的固定版本
https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts/tree/58710a4b342a6f8b3e4b1a87b51def0e2121bcc6
ORFS_FLOW 設為該 checkout 的 flow/ 絕對路徑。SKY130HD 設為含 sky130_fd_sc_hd.tlef 和 sky130_fd_sc_hd_merged.lef 的實體設計目錄，同一套 LEF 也可從 ORFS 平台的 lef/ 目錄取得。LIBERTY 設為合成使用的 TT 1.8 V、25 °C .lib 絕對路徑。在 physical 工具流程產出最終的 .odb 和 .def 後執行

    bash signoff/checks.sh baseline
    bash signoff/checks.sh compressor
    bash signoff/equivalence.sh baseline
    bash signoff/equivalence.sh compressor

若要將標準元件的 FEOL 規則一併納入，以額外的 front_end.sh 開啟該群組，資料庫另存為 drc_feol.lyrdb。前後端群組使用同一份開源規則檔，資料庫記錄該規則檔實作項目在本版圖上的結果。此專案為課程 PE 巨集，無封裝焊墊、ESD 或整晶片認證。

另外完成的 FEOL＋BEOL＋OFFGRID 兩版都得到 0 個標記，各資料庫含 381 個規則類別。這次僅把 FEOL 由 False 切為 True，未新增規則豁免。詳見 summary.csv、drc_feol.log 與 drc_feol.lyrdb。
