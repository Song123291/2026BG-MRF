import urllib.request, urllib.parse, json, io, time
def fetch(url, timeout=25):
    req = urllib.request.Request(url, headers={'User-Agent':'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'})
    return urllib.request.urlopen(req, timeout=timeout).read().decode('utf-8','replace')
queries = [
 ("Luo UAMP OTFS sparse Bayesian learning channel estimation", 'Luo'),
 ("unified approximate message passing sparse Bayesian learning channel estimation OTFS", 'UAMP'),
 ("non-uniform block sparse Bayesian learning OTFS channel estimation", 'block'),
 ("OTFS Doppler squint effect modeling analysis wideband time-varying", 'squint'),
 ("iterative message passing symbol detection OTFS Raviteja", 'Raviteja MP'),
 ("nonuniform block sparse prior Bayesian channel estimation OTFS delay Doppler", 'nonuniform'),
]
out = io.open('refs_raw2.txt','w',encoding='utf-8')
for q,tag in queries:
    out.write('='*90+'\nQ[%s]: %s\n'%(tag,q))
    url = 'https://api.crossref.org/works?rows=6&query.bibliographic=' + urllib.parse.quote(q)
    try:
        d = json.loads(fetch(url))
        for it in d['message']['items']:
            t=(it.get('title') or ['?'])[0]
            a=', '.join([x.get('family','') for x in it.get('author',[])][:5])
            c=(it.get('container-title') or ['?'])[0]
            y=it.get('issued',{}).get('date-parts',[['?']])[0][0]
            out.write('  T: %s\n  A: %s\n  J: %s | %s | v %s | p %s\n'%(t,a,c,y,it.get('volume'),it.get('page')))
    except Exception as e:
        out.write('  ERR %r\n'%(e,))
    time.sleep(0.4)
out.close(); print('done')
