# -*- coding: utf-8 -*-
import urllib.request, urllib.error, ssl
ctx=ssl._create_unverified_context()
urls=[
 'https://gitee.com/majinju/sjsj',
 'https://gitee.com/majinju/sjsj/commit/275db190',
 'https://gitee.com/majinju/sjsj/blob/master/AGENTS.md',
 'https://gitee.com/majinju/sjsj/blob/master/services/sjsj/src/test/java/cn/trimdata/sjsj/deploy/DeploySmokeTest.java',
]
for u in urls:
    try:
        req=urllib.request.Request(u,headers={'User-Agent':'Mozilla/5.0'})
        with urllib.request.urlopen(req,timeout=12,context=ctx) as r:
            b=r.read(300).decode('utf-8','ignore')
            print(r.status,u.split('/')[-1][:40],'OK')
    except urllib.error.HTTPError as e:
        print('HTTP',e.code,u.split('/')[-1][:40])
    except Exception as e:
        print('ERR',str(e)[:60],u.split('/')[-1][:40])
