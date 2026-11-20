import urllib.request, urllib.parse, json, io, time
def fetch(url, timeout=25):
    req = urllib.request.Request(url, headers={'User-Agent':'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'})
    return urllib.request.urlopen(req, timeout=timeout).read().decode('utf-8','replace')
queries = [
 ("Luo approximate message passing sparse Bayesian learning channel estimation", 'Luo'),
 ("Raviteja iterative message passing detection decoding OTFS", 'Raviteja'),
 ("Raviteja OTFS symbol detection turbo equalization", 'Raviteja2'),
 ("channel estimation OTFS UAMP-SBL universal approximate message passing sparse Bayesian", 'uampsbl'),
 ("Tipping sparse Bayesian learning relevance vector machine Journal of Machine Learning Research 2001", 'Tipping'),
]
out = io.open('refs_raw3.txt','w',encoding='utf-8')
for q,tag in queries:
    out.write('='*90+'\nQ[%s]: %s\n'%(tag,q))
    for url in ['https://api.crossref.org/works?rows=8&query.bibliographic='+urllib.parse.quote(q),
                'https://api.crossref.org/works?rows=8&query.author='+urllib.parse.quote(q.split()[0])+'&query.bibliographic='+urllib.parse.quote(' '.join(q.split()[1:]))]:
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
        out.write('  ---\n')
        time.sleep(0.3)
out.close(); print('done')
