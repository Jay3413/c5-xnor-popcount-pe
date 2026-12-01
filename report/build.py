"""Build the six-page report from its HTML template and the experiment evidence."""
from pathlib import Path
import base64
import csv
import re
import sys
from string import Template

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
DESIGNS = ('baseline', 'compressor')
params = {}

def last(pattern, contents):
    return re.findall(pattern, contents, flags=re.MULTILINE)[-1]

def embed(path):
    return "data:image/png;base64," + base64.b64encode(path.read_bytes()).decode()

def row(*items):
    return "<tr>" + "".join(f"<td>{value}</td>" for value in items) + "</tr>"

def delta(a, b):
    return f"{(b/a-1)*100:+.2f}%"

def fmt(n, digits):
    return f"{n:,.{digits}f}"

def physical(design):
    folder = ROOT / 'physical/build' / design
    route = (folder / 'route.log').read_text()
    slack = (folder / 'slack.rpt').read_text()
    area = (folder / 'area.stat').read_text()
    period = (folder / 'period.rpt').read_text() if (folder / 'period.rpt').exists() else route
    area_route = (folder / 'area.rpt').read_text() if (folder / 'area.rpt').exists() else route
    assert int(last(r'Number of violations = (\d+)\.', route)) == 0
    period_min, fmax = last(r'period_min = ([\d.]+) fmax = ([\d.]+)', period)
    setup, hold = re.findall(r'worst slack ([\d.]+)', slack)
    return dict(area=float(last(r'Design area (\d+(?:\.\d+)?) u\^2',area_route)),
        mapped=float(last(r'Chip area for module .*?: ([\d.]+)',area)),
        setup=float(setup), hold=float(hold), period=float(period_min), fmax=float(fmax),
        wire=int(last(r'^Total wire length = (\d+) um\.',route)),
        via=int(last(r'^Total number of vias = (\d+)\.',route)))

with (ROOT/'power/summary.csv').open() as file:
    data = {(r['design'],float(r['period_ns'])):r for r in csv.DictReader(file) if r['stage']=='routed'}
periods=sorted({k[1] for k in data})
assert len(periods) >= 2 and 20 in periods
params['POWER_ROWS']=''
for period in periods:
    rr=[data[v,period] for v in DESIGNS]
    status='／'.join('通過' if float(r['setup_slack_ns'])>=0 else '違反' for r in rr)
    mW=[float(r['total_mW']) for r in rr]
    energy=[float(r['energy_pJ_per_dot']) for r in rr]
    params['POWER_ROWS']+=row(fmt(period,1),fmt(1000/period,2),fmt(float(rr[0]['binary_GOPS']),2),*(fmt(n,4) for n in mW),*(fmt(n,3) for n in energy),status)
phys=[physical(d) for d in DESIGNS]
params['PHYS_ROWS']=''
for key, label, digits in [('mapped','映射後面積（µm²）',1),('area','繞線後元件面積（µm²）',0),('wire','訊號總線長（µm）',0),('via','導孔總數',0),('period','最小週期（ns）',2),('fmax','估算 Fmax（MHz）',2)]:
    a,b=[q[key] for q in phys]
    params['PHYS_ROWS']+=row(label,fmt(a,digits),fmt(b,digits),delta(a,b))
for key,label in [('setup','建立裕量（ns）'),('hold','保持裕量（ns）')]:
    a,b=[q[key] for q in phys]
    params['PHYS_ROWS']+=row(label,fmt(a,2),fmt(b,2),f'{b-a:+.2f} ns')

nom=[data[d,20] for d in DESIGNS]
for prefix,met,digits in [('PW','total_mW',4),('EN','energy_pJ_per_dot',3),('PIN','annotated_pins',0)]:
    a,b=[float(r[met]) for r in nom]
    params[prefix+'B'],params[prefix+'C'],params[prefix+'D']=fmt(a,digits),fmt(b,digits),delta(a,b)
params['ETEXT']='增加' if float(nom[1]['energy_pJ_per_dot'])>float(nom[0]['energy_pJ_per_dot']) else '下降'
params['EABS']=params['END'].lstrip('+-')
params['EBITB'],params['EBITC']=[fmt(float(r['energy_pJ_per_dot'])*1000/128,2) for r in nom]
params['AREAD']=delta(phys[0]['area'],phys[1]['area']).lstrip('+')
params['FREQD']=delta(phys[0]['fmax'],phys[1]['fmax']).lstrip('+')
for i,d in enumerate(DESIGNS):
    params['LAY'+str(i)]=embed(ROOT/'signoff/build'/d/'layout.png')
    params['FMAX'+str(i)]=fmt(phys[i]['fmax'],2)
params['BOUNDARY']=embed(ROOT/'demo/boundary.png')
params['SIGNOFF']=(HERE/'signoff-text.txt').read_text().strip() if (HERE/'signoff-text.txt').is_file() else '兩版的詳細繞線器最後一次迭代皆為零違規。GDS 層級的規則檢查與 LVS 比對範圍、結果及限制，詳見專案 signoff 目錄。'
power_plot = ROOT/'power/tradeoff.png'
if not power_plot.exists():
    import io
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    fig,ax=plt.subplots(figsize=(5.6,2.15),layout="constrained")
    for d,color,marker in zip(DESIGNS,['#313b47','#298078'],['o','s']):
        vals=[data[d,p] for p in sorted(periods,reverse=True) if float(data[d,p]['setup_slack_ns']) >= 0]
        ax.plot([float(v['binary_GOPS']) for v in vals],[float(v['energy_pJ_per_dot']) for v in vals],marker=marker,color=color,label=d.capitalize(),linewidth=1.8)
    ax.set(xlabel='Equivalent throughput (binary GOPS)',ylabel='Energy (pJ/dot)')
    ax.grid(axis='y',alpha=.25); ax.legend(frameon=False,fontsize=8)
    buf=io.BytesIO(); fig.savefig(buf,format='png',dpi=185); plt.close(fig)
    params['PLOT']="data:image/png;base64,"+base64.b64encode(buf.getvalue()).decode()
else:
    params['PLOT']=embed(power_plot)
html=Template((HERE/'article.template.html').read_text()).substitute(params)
(HERE/'C5-report.html').write_text(html)
if '--html-only' not in sys.argv:
    from playwright.sync_api import sync_playwright
    import shutil
    with sync_playwright() as pw:
        b=pw.chromium.launch(executable_path=shutil.which('chromium') or None,args=['--no-sandbox','--disable-dev-shm-usage'])
        page=b.new_page(); page.set_content(html,wait_until='load'); page.evaluate('document.fonts.ready')
        page.pdf(path=HERE/'C5-report.pdf',prefer_css_page_size=True,print_background=True)
        b.close()
