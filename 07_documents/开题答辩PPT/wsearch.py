import urllib.request, urllib.parse, json, sys
def fetch(url, timeout=25):
    req = urllib.request.Request(url, headers={'User-Agent':'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'})
    return urllib.request.urlopen(req, timeout=timeout).read().decode('utf-8','replace')
q = sys.argv[1]
url = 'https://api.crossref.org/works?rows=6&query.bibliographic=' + urllib.parse.quote(q)
try:
    d = json.loads(fetch(url))
    for it in d['message']['items']:
        print('---')
        print('T:', (it.get('title') or ['?'])[0])
        print('A:', ', '.join([a.get('family','') for a in it.get('author',[])][:6]))
        print('J:', (it.get('container-title') or ['?'])[0], '|', it.get('issued',{}).get('date-parts',[['?']])[0][0], '| vol', it.get('volume'), '| p', it.get('page'))
except Exception as e:
    print('ERR', repr(e))
