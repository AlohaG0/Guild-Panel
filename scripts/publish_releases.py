"""Publish the Guild Panel package and its native texture."""
import base64
import hashlib
import io
import json
import os
from pathlib import Path
import subprocess
import urllib.request
import zipfile

repo = os.environ['GITHUB_REPOSITORY']
assert repo == 'AlohaG0/Guild-Panel'
source = os.environ['GITHUB_SHA']
tag = 'v0.4.2'
filename = 'GuildPanel-0.4.2.zip'
transport = 'scripts/' + filename + '.base64'
expected = '94e0ca22b4284db687d91c6e4bae09b5145527c9e2e05c4ad82a521bc55a5721'
names = ['GuildPanel/' + n for n in ['GuildPanel.toc', 'Model.lua', 'Client.lua', 'UI.lua', 'Chat.lua', 'Core.lua', 'README.md', 'HeadHunters.tga']]

def api(path, data=None, method=None):
    body = None if data is None else json.dumps(data).encode()
    request = urllib.request.Request('https://api.github.com/repos/' + repo + '/' + path,
        data=body, method=method, headers={'Authorization':'Bearer ' + os.environ['GH_TOKEN'],
        'Accept':'application/vnd.github+json', 'Content-Type':'application/json'})
    with urllib.request.urlopen(request) as response:
        return json.load(response)

if not Path(transport).exists():
    print('No pending package')
    raise SystemExit(0)
data = base64.b64decode(Path(transport).read_text(encoding='ascii'), validate=True)
assert hashlib.sha256(data).hexdigest() == expected
with zipfile.ZipFile(io.BytesIO(data)) as archive:
    assert archive.namelist() == names and archive.testzip() is None
    for name in names:
        if name.endswith('.tga'):
            texture = archive.read(name)
        else:
            assert Path(name).read_bytes().replace(b'\r\n', b'\n') == archive.read(name).replace(b'\r\n', b'\n'), name
assert api('git/ref/heads/main')['object']['sha'] == source, 'Source branch advanced; retry after review'
blob = api('git/blobs', {'content':base64.b64encode(texture).decode(), 'encoding':'base64'})
base = api('git/commits/' + source)['tree']['sha']
tree = api('git/trees', {'base_tree':base, 'tree':[
    {'path':'GuildPanel/HeadHunters.tga','mode':'100644','type':'blob','sha':blob['sha']},
    {'path':transport,'mode':'100644','type':'blob','sha':None}]})
commit = api('git/commits', {'message':'Add Head Hunters texture for Guild Panel 0.4.2',
    'tree':tree['sha'],'parents':[source]})
target = commit['sha']
api('git/refs/heads/main', {'sha':target,'force':False}, method='PATCH')

def gh(*args):
    result = subprocess.run(['gh', *args], capture_output=True, text=True)
    if result.returncode:
        raise SystemExit('GitHub CLI failed: ' + result.stderr.replace(os.environ['GH_TOKEN'], '***')[:700])
    return result.stdout

artifact = Path('dist') / filename
artifact.parent.mkdir(exist_ok=True)
artifact.write_bytes(data)
releases = api('releases?per_page=100')
release = next((r for r in releases if r['tag_name'] == tag), None)
if release is None:
    gh('release','create',tag,'--repo',repo,'--draft','--target',target,
        '--title','Guild Panel 0.4.2 - Head Hunters','--notes-file','releases/GuildPanel-0.4.2.md')
    release = next(r for r in api('releases?per_page=100') if r['tag_name'] == tag)
asset = next((a for a in release['assets'] if a['name'] == filename),None)
if asset is None:
    gh('release','upload',tag,str(artifact),'--repo',repo)
verified = api('releases/' + str(release['id']))
asset = next(a for a in verified['assets'] if a['name'] == filename)
assert asset['state'] == 'uploaded' and asset['digest'] == 'sha256:' + expected
gh('release','edit',tag,'--repo',repo,'--draft=false','--latest=true')
print('Published ' + verified['html_url'])
print('Verified sha256:' + expected)
