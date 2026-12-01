# C5 · 64 位元 XNOR–Popcount 運算單元

這個 CMOS VLSI 期末專題用 Verilog 實作兩種二值神經網路內積電路，在相同 SKY130 HD 條件下比較加法鏈及壓縮樹。兩版都在輸入取樣後的下一個時脈上升沿產生結果，每拍可接收一對新向量。

[六頁技術報告（PDF）](report/C5-report.pdf) · [展示簡報（PDF）](slides/C5-talk.pdf) · [可編輯 PowerPoint](slides/C5-talk.pptx) · [兩頁提案](proposal/C5-proposal.pdf) · [中文重跑說明](README.txt)

| 繞線後估算 | 加法鏈＋仿射運算 | 壓縮樹＋門檻 |
|---|---:|---:|
| 標準元件面積（µm²） | 5,916 | 6,421 |
| 最高時脈（MHz） | 179.06 | 187.66 |
| 50 MHz 下的功耗（mW） | 0.7156 | 0.7499 |
| 每次 64 維內積能量（pJ，50 MHz） | 14.313 | 14.998 |

在 50 MHz 下，兩版吞吐量相同，加法鏈的面積與能耗較低。目標週期縮短到 5.5 ns 時，加法鏈的 setup 裕量為 −0.08 ns，壓縮樹為 +0.17 ns。以上估算使用 TT、1.8 V、25 °C，功耗來自相同輸入活動與繞線寄生參數。

## 重跑功能測試

安裝 Python 3.10+、Icarus Verilog 與 Bash 後，在儲存庫根目錄執行：

```bash
bash verify/run.sh
```

每版比對 3,088 組測試資料，涵蓋全部 65 種匹配數。門檻為 33 個匹配位元，等於門檻時輸出 1。[門檻案例波形](demo/boundary.png)

## 實驗資料

- [兩版 Verilog](rtl/) 與 [Python 參考模型](verify/reference.py)
- [實體設計結果](physical/results.csv) 與 [功耗及時脈掃描](power/summary.csv)
- [GDS、DRC 與 LVS 驗證結果](signoff/summary.csv)
