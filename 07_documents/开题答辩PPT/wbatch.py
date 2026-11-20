import urllib.request, urllib.parse, json, sys, time
def fetch(url, timeout=25):
    req = urllib.request.Request(url, headers={'User-Agent':'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'})
    return urllib.request.urlopen(req, timeout=timeout).read().decode('utf-8','replace')
queries = [
 "OTFS orthogonal time frequency space modulation Hadani",
 "off-grid sparse Bayesian learning OTFS channel estimation",
 "sparse Bayesian learning and the relevance vector machine Tipping",
 "two-dimensional structured turbo compressed sensing OTFS channel estimation Markov random field",
 "clustered sparse OTFS off-grid turbo variational Bayesian inference",
 "UAMP sparse Bayesian learning channel estimation universal approximate message passing",
 "OTFS Doppler squint effect channel model",
 "DSE-aware off-grid sparse Bayesian learning OTFS channel estimation Doppler squint",
 "Bayesian joint channel estimation data detection LEO-OTFS",
 "superimposed pilot message passing joint channel estimation detection OTFS",
 "3GPP non-terrestrial networks study propagation delay Doppler NTN TR 38.811",
 "OTFS channel estimation sparse Bayesian learning zero forcing LMMSE comparison",
]
for q in queries:
    print('='*90); print('Q:', q)
    url = 'https://api.crossref.org/works?rows=4&query.bibliographic=' + urllib.parse.quote(q)
    try:
        d = json.loads(fetch(url))
        for it in d['message']['items']:
            t=(it.get('title') or ['?'])[0]
            a=', '.join([x.get('family','') for x in it.get('author',[])][:5])
            c=(it.get('container-title') or ['?'])[0]
            y=it.get('issued',{}).get('date-parts',[['?']])[0][0]
            print('  T:',t); print('  A:',a); print('  J:',c,'|',y,'| v',it.get('volume'),'| p',it.get('page'))
    except Exception as e:
        print('  ERR', repr(e))
    time.sleep(0.4)
