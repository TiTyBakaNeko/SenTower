# -*- coding: utf-8 -*-
"""
Full-scale JLPT N5-N1 Vocabulary Alignment Audit & Automated Cleaner (7,972 entries).

Detects and repairs historical open-source dictionary misalignments across
data/vocab_n5.json .. data/vocab_n1.json:
  1. Empty Chinese meanings (134 entries)
  2. Grammar-note leakage into meaning_zh (e.g., [名詞]＋の＋上/下, 助词提示主题, multiline notes)
  3. Substring-lookup garbage & bad EN->ZH glosses (e.g., v-n5-0142 ～回 -> 大叔腔,
     ～人 -> 澳大利亚人, ～個 -> [法] 孽息, ～など -> [化] 乙基, 蕎麦 -> [地名] 索巴)
  4. Affix (~ / ～) & counter misalignments across N5-N1
  5. Kun'yomi / On'yomi reading-meaning mismatches (e.g., 本/ほん -> book, 辛い/からい -> spicy,
     落す/おとす -> drop, 踊り/おどり -> dance, 丘/おか -> hill, 大家/おおや -> landlord)
  6. Kanji leaked into reading field (swapped surface/reading in N4, ～増し in N1)
  7. Unbalanced parentheses/brackets and dangling punctuation / English morphology artifacts

Usage:
  python tools/audit_vocab_alignment.py             # audit, repair in-place, and verify
  python tools/audit_vocab_alignment.py --check     # audit-only (exit non-zero on any defect)
"""

from __future__ import annotations

import argparse
import glob
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT / "data"

# Authoritative per-ID fixes: id -> {"meaning_zh": ..., optional "surface": ..., optional "reading": ...}
EXACT_FIXES: dict[str, dict[str, str]] = {
    # ==================== N5 (Critical beginner vocab & counters) ====================
    "v-n5-0142": {"meaning_zh": "（量词）～次，～回"},
    "v-n5-0143": {"meaning_zh": "（量词）～层（楼层）"},
    "v-n5-0153": {"meaning_zh": "花费（时间、金钱）；挂着"},
    "v-n5-0157": {"meaning_zh": "（量词）～个月"},
    "v-n5-0162": {"meaning_zh": "风；微风"},
    "v-n5-0164": {"meaning_zh": "（人的敬称）位；方法，方式"},
    "v-n5-0167": {"meaning_zh": "（接尾）～月（月份）"},
    "v-n5-0178": {"meaning_zh": "辣的；咸的"},
    "v-n5-0181": {"meaning_zh": "（接尾）显得……；感到……（第三人称）"},
    "v-n5-0218": {"meaning_zh": "请（给我……）；请（做……）"},
    "v-n5-0242": {"meaning_zh": "（量词）～个（小物品）"},
    "v-n5-0244": {"meaning_zh": "（接尾）～语，～语言"},
    "v-n5-0264": {"meaning_zh": "这个（连体词）"},
    "v-n5-0269": {"meaning_zh": "（接尾）～左右，～前后（时间）"},
    "v-n5-0286": {"meaning_zh": "后年"},
    "v-n5-0295": {"meaning_zh": "（量词）～小时"},
    "v-n5-0299": {"meaning_zh": "下面；下方"},
    "v-n5-0315": {"meaning_zh": "（接尾）整个～期间；全～"},
    "v-n5-0316": {"meaning_zh": "（量词）～周，～星期"},
    "v-n5-0326": {"meaning_zh": "（接尾）～人（国籍、身份）"},
    "v-n5-0332": {"meaning_zh": "（接尾）过～（时间）；过于～"},
    "v-n5-0361": {"meaning_zh": "那里，那儿"},
    "v-n5-0364": {"meaning_zh": "外面，外部"},
    "v-n5-0365": {"meaning_zh": "那个（连体词）"},
    "v-n5-0368": {"meaning_zh": "那个（代词）"},
    "v-n5-0371": {"meaning_zh": "（量词）～台，～辆（机械、车辆）"},
    "v-n5-0384": {"meaning_zh": "（接尾）～们（复数后缀）"},
    "v-n5-0443": {"meaning_zh": "（量词）～次，～回；～度"},
    "v-n5-0454": {"meaning_zh": "（接尾）～的时候"},
    "v-n5-0465": {"meaning_zh": "隔壁，旁边"},
    "v-n5-0479": {"meaning_zh": "里面，当中"},
    "v-n5-0486": {"meaning_zh": "（接尾）～等等，～之类"},
    "v-n5-0495": {"meaning_zh": "（接头）什么～，哪一种～"},
    "v-n5-0500": {"meaning_zh": "（量词）～号，～天"},
    "v-n5-0505": {"meaning_zh": "（量词）～人（人数）"},
    "v-n5-0511": {"meaning_zh": "（量词）～年"},
    "v-n5-0520": {"meaning_zh": "（量词）～杯，～碗"},
    "v-n5-0551": {"meaning_zh": "（量词）～号；第～"},
    "v-n5-0590": {"meaning_zh": "（量词）～分钟"},
    "v-n5-0603": {"meaning_zh": "其他，另外，别的"},
    "v-n5-0610": {"meaning_zh": "书，书籍"},
    "v-n5-0611": {"meaning_zh": "（量词）～根，～支，～瓶（细长物）"},
    "v-n5-0621": {"meaning_zh": "前面；以前"},
    "v-n5-0622": {"meaning_zh": "（接尾）～之前；～前面"},
    "v-n5-0660": {"meaning_zh": "喂（打电话用语）"},
    "v-n5-0666": {"meaning_zh": "（接尾）～店，～铺"},
    "v-n5-0675": {"meaning_zh": "做，干；给（平辈/晚辈/动植物）"},
    "v-n5-0697": {"meaning_zh": "收录机（收音录音机）"},

    # ==================== N4 ====================
    "v-n4-0002": {"meaning_zh": "（接尾）～区（行政区）"},
    "v-n4-0019": {"meaning_zh": "（量词）～个月"},
    "v-n4-0031": {"meaning_zh": "停止，平息（雨、风等）"},
    "v-n4-0043": {"meaning_zh": "（敬语）是；有，存在"},
    "v-n4-0086": {"meaning_zh": "停止，放弃，辞去"},
    "v-n4-0107": {"meaning_zh": "（する的自谦语）做，办"},
    "v-n4-0111": {"surface": "嘘", "reading": "うそ", "meaning_zh": "谎言，假话"},
    "v-n4-0188": {"meaning_zh": "（接尾）做完～；竟然～（表遗憾）"},
    "v-n4-0199": {"meaning_zh": "（する的尊他语）做，进行"},
    "v-n4-0232": {"meaning_zh": "（接尾）～员（成员）"},
    "v-n4-0235": {"surface": "頂く", "reading": "いただく", "meaning_zh": "（吃/喝/收下的自谦语）领受，享用"},
    "v-n4-0249": {"meaning_zh": "（接尾）净是～，只～；刚刚～"},
    "v-n4-0251": {"meaning_zh": "（接尾）开始～，突然～起来"},
    "v-n4-0254": {"surface": "挨拶する", "reading": "あいさつする", "meaning_zh": "打招呼，寒暄，致辞"},
    "v-n4-0299": {"meaning_zh": "应该，理应如此"},
    "v-n4-0305": {"meaning_zh": "（いる的自谦语）在，处于"},
    "v-n4-0306": {"meaning_zh": "（言う的自谦语）说，名叫"},
    "v-n4-0309": {"meaning_zh": "（見る的尊他语）看，观看"},
    "v-n4-0322": {"meaning_zh": "大家，全体，所有"},
    "v-n4-0328": {"meaning_zh": "舞蹈，跳舞"},
    "v-n4-0337": {"meaning_zh": "（あげる的自谦语）敬赠，奉上"},
    "v-n4-0352": {"surface": "一杯", "reading": "いっぱい", "meaning_zh": "满满的，充满；尽全力"},
    "v-n4-0361": {"meaning_zh": "（接尾）小～（对孩子或亲密女性的爱称）"},
    "v-n4-0381": {"meaning_zh": "（接尾）继续做～，持续～"},
    "v-n4-0387": {"meaning_zh": "（接尾）容易～，易于～"},
    "v-n4-0401": {"meaning_zh": "空出，腾出；开着"},
    "v-n4-0410": {"meaning_zh": "（いる/行く/来る的尊他语）在；来；去"},
    "v-n4-0419": {"meaning_zh": "（接尾）开始做～"},
    "v-n4-0422": {"meaning_zh": "声音，声响"},
    "v-n4-0441": {"meaning_zh": "（接尾）保持～原样，照旧"},
    "v-n4-0444": {"meaning_zh": "根据～，据～所说"},
    "v-n4-0485": {"meaning_zh": "（接尾）做完～，结束～"},
    "v-n4-0504": {"meaning_zh": "（接尾）～先生，～女士，～大人（敬称）"},
    "v-n4-0506": {"meaning_zh": "下降，降低，垂下；退后"},
    "v-n4-0524": {"meaning_zh": "（食べる/飲む的尊他语）吃，喝，请用"},
    "v-n4-0528": {"meaning_zh": "（接尾）每隔～，相隔～"},
    "v-n4-0530": {"meaning_zh": "（接头敬语）贵～，尊～"},
    "v-n4-0549": {"meaning_zh": "（灯/火）点亮，着火；启动"},
    "v-n4-0551": {"surface": "格好", "reading": "かっこう", "meaning_zh": "装束，样子，姿态"},
    "v-n4-0554": {"meaning_zh": "弄掉，遗失；使落下"},
    "v-n4-0564": {"meaning_zh": "（言う的尊他语）说，讲"},
    "v-n4-0583": {"meaning_zh": "工厂"},
    "v-n4-0588": {"meaning_zh": "关于～，就～而言"},
    "v-n4-0609": {"meaning_zh": "有用，起作用，有帮助"},
    "v-n4-0625": {"meaning_zh": "（接尾）～镇，～街区"},
    "v-n4-0636": {"surface": "お陰", "reading": "おかげ", "meaning_zh": "幸亏，托……的福"},
    "v-n4-0643": {"meaning_zh": "（接尾）难以～，不容易～"},
    "v-n4-0648": {"meaning_zh": "（接尾）第～（序数后缀）"},
    "v-n4-0656": {"surface": "嬉しい", "reading": "うれしい", "meaning_zh": "高兴的，喜悦的"},

    # ==================== N3 ====================
    "v-n3-0058": {"meaning_zh": "湿度"},
    "v-n3-0084": {"meaning_zh": "下方，下游，下边"},
    "v-n3-0216": {"meaning_zh": "数，数字；若干"},
    "v-n3-0243": {"meaning_zh": "办完，弄完，结束"},
    "v-n3-0244": {"meaning_zh": "角落，墙角"},
    "v-n3-0252": {"meaning_zh": "擦肩而过；意见分歧"},
    "v-n3-0255": {"meaning_zh": "生，生命；出生"},
    "v-n3-0283": {"meaning_zh": "生物，有机体"},
    "v-n3-0328": {"meaning_zh": "到处，各处"},
    "v-n3-0385": {"meaning_zh": "我开动了（餐前致谢语）"},
    "v-n3-0388": {"meaning_zh": "集市，市场"},
    "v-n3-0392": {"meaning_zh": "集市，菜市场，批发市场"},
    "v-n3-0402": {"meaning_zh": "不知不觉间"},
    "v-n3-0419": {"meaning_zh": "以来，从那以后"},
    "v-n3-0436": {"meaning_zh": "表面，上面，外层"},
    "v-n3-0437": {"meaning_zh": "鱼"},
    "v-n3-0466": {"meaning_zh": "柄，把手（刀柄等）"},
    "v-n3-0478": {"meaning_zh": "得到，获得，赢得"},
    "v-n3-0498": {"meaning_zh": "房东"},
    "v-n3-0499": {"meaning_zh": "小山丘，高地"},
    "v-n3-0504": {"meaning_zh": "按住，压住，控制，抑制"},
    "v-n3-0527": {"meaning_zh": "你（粗鲁或亲密称呼）"},
    "v-n3-0549": {"meaning_zh": "贝，贝壳，贝类"},
    "v-n3-0569": {"meaning_zh": "翘曲，反卷，向后弯"},
    "v-n3-0642": {"meaning_zh": "上卷；上方，上游；朝廷"},
    "v-n3-0650": {"meaning_zh": "空的，空无一物"},
    "v-n3-0766": {"meaning_zh": "黄金，金子；金钱"},
    "v-n3-0778": {"meaning_zh": "句，短语，俳句"},
    "v-n3-0814": {"meaning_zh": "衔着，叼着"},
    "v-n3-0817": {"meaning_zh": "训读（汉字的日语固有读音）；教诲"},
    "v-n3-0822": {"meaning_zh": "下等，下卷，下方"},
    "v-n3-0942": {"meaning_zh": "垃圾，废物"},
    "v-n3-0954": {"meaning_zh": "今日，如今"},
    "v-n3-1005": {"meaning_zh": "圆形，圆圈"},
    "v-n3-1020": {"meaning_zh": "都城，京城"},
    "v-n3-1052": {"meaning_zh": "饭，饭菜（口语）"},
    "v-n3-1056": {"meaning_zh": "棉，棉花"},
    "v-n3-1068": {"meaning_zh": "文字，字符"},
    "v-n3-1075": {"meaning_zh": "原本，根源，从前"},
    "v-n3-1091": {"meaning_zh": "翻译，译文"},
    "v-n3-1133": {"meaning_zh": "星期几"},
    "v-n3-1232": {"meaning_zh": "教导，教义，学说"},
    "v-n3-1236": {"meaning_zh": "角，角度"},
    "v-n3-1248": {"meaning_zh": "（接尾）～观，看法，观点"},
    "v-n3-1254": {"meaning_zh": "器官；机关"},
    "v-n3-1264": {"meaning_zh": "限度，止境，告一段落"},
    "v-n3-1267": {"meaning_zh": "痛苦，烦恼，困难"},
    "v-n3-1270": {"meaning_zh": "经过，原委，来龙去脉"},
    "v-n3-1279": {"meaning_zh": "公演，公开演出"},
    "v-n3-1334": {"meaning_zh": "具备，配备"},
    "v-n3-1338": {"meaning_zh": "荞麦面，荞麦"},
    "v-n3-1352": {"meaning_zh": "稻田，水田"},
    "v-n3-1353": {"meaning_zh": "其他，别的"},
    "v-n3-1355": {"meaning_zh": "大，巨大"},
    "v-n3-1426": {"meaning_zh": "球，珠子；硬币"},
    "v-n3-1468": {"meaning_zh": "地平线"},
    "v-n3-1473": {"meaning_zh": "中间，当中，……之中"},
    "v-n3-1488": {"meaning_zh": "给我吧，请……（口语）"},
    "v-n3-1581": {"meaning_zh": "请多关照"},
    "v-n3-1611": {"meaning_zh": "岁月，年月，光阴"},
    "v-n3-1612": {"meaning_zh": "图书，书籍"},
    "v-n3-1624": {"meaning_zh": "留宿，让……过夜"},
    "v-n3-1681": {"meaning_zh": "日，天，日期"},
    "v-n3-1697": {"meaning_zh": "价格，价值，价钱"},
    "v-n3-1736": {"meaning_zh": "唉，呵（叹气或应答声）"},
    "v-n3-1739": {"meaning_zh": "梅雨，梅雨季节"},
    "v-n3-1819": {"meaning_zh": "额头，前额"},
    "v-n3-1821": {"meaning_zh": "搬家，迁居"},
    "v-n3-1839": {"meaning_zh": "表格，图表，一览表"},
    "v-n3-1850": {"meaning_zh": "品格，风雅；商品"},
    "v-n3-1855": {"meaning_zh": "（接头）不～，无～"},
    "v-n3-1856": {"meaning_zh": "（接头）无～，没～"},
    "v-n3-1871": {"meaning_zh": "曲调，音调；关节，木节"},
    "v-n3-1884": {"meaning_zh": "边缘，边沿，框"},
    "v-n3-1885": {"meaning_zh": "打，敲击，撞"},
    "v-n3-1936": {"meaning_zh": "到处，各处"},
    "v-n3-1986": {"meaning_zh": "混合，搀和，搅拌"},
    "v-n3-1992": {"meaning_zh": "祭典，节日，庆典"},
    "v-n3-2049": {"meaning_zh": "相貌，面相，阶段，形态"},
    "v-n3-2051": {"meaning_zh": "陪伴，顺从，沿袭"},
    "v-n3-2052": {"meaning_zh": "僧侣，和尚"},
    "v-n3-2068": {"meaning_zh": "一对，一双，一套"},
    "v-n3-2082": {"meaning_zh": "（量词）～栋（房屋）；屋脊"},
    "v-n3-2094": {"meaning_zh": "困难，难处，缺陷"},
    "v-n3-2095": {"meaning_zh": "声音，音色"},
    "v-n3-2100": {"meaning_zh": "（量词）～败（失败次数）"},
    "v-n3-2105": {"meaning_zh": "班，小组，分队"},
    "v-n3-2106": {"meaning_zh": "开本（纸张/书籍尺寸）；印章"},
    "v-n3-2107": {"meaning_zh": "版本，版次"},
    "v-n3-2108": {"meaning_zh": "石碑，纪念碑"},
    "v-n3-2123": {"meaning_zh": "股，胯，大腿内侧"},

    # ==================== N2 ====================
    "v-n2-0026": {"meaning_zh": "（接头）诸～，各～，各种～"},
    "v-n2-0027": {"meaning_zh": "（接尾）～所，～处，～场所"},
    "v-n2-0029": {"meaning_zh": "（接头）女～，女性相关的～"},
    "v-n2-0030": {"meaning_zh": "（量词）～女（排行第几的女儿）"},
    "v-n2-0031": {"meaning_zh": "（接头）省～，节省～"},
    "v-n2-0033": {"meaning_zh": "（接尾）～商，～业者"},
    "v-n2-0034": {"meaning_zh": "（量词）～胜（胜利次数）"},
    "v-n2-0035": {"meaning_zh": "（量词）～条（条款、条文）"},
    "v-n2-0036": {"meaning_zh": "（接尾）～场，～场所"},
    "v-n2-0063": {"meaning_zh": "消防局，消防队"},
    "v-n2-0086": {"meaning_zh": "皱纹，褶皱"},
    "v-n2-0117": {"meaning_zh": "水面"},
    "v-n2-0119": {"meaning_zh": "一直，始终，……得多"},
    "v-n2-0129": {"meaning_zh": "（接尾）过于～，太～"},
    "v-n2-0147": {"meaning_zh": "（接尾）已～，～完毕"},
    "v-n2-0151": {"meaning_zh": "整齐排成一列，一排排"},
    "v-n2-0152": {"meaning_zh": "拖鞋"},
    "v-n2-0173": {"meaning_zh": "（量词）～席，～座（座位）"},
    "v-n2-0188": {"meaning_zh": "（接尾）～船（船只类别）"},
    "v-n2-0189": {"meaning_zh": "（量词）～战，～场比赛"},
    "v-n2-0191": {"meaning_zh": "（接尾）～前，～之前"},
    "v-n2-0207": {"meaning_zh": "（接尾）沿着～"},
    "v-n2-0208": {"meaning_zh": "（接头）总～，全～"},
    "v-n2-0209": {"meaning_zh": "（量词）～艘（船只）"},
    "v-n2-0223": {"meaning_zh": "日式草鞋，草履"},
    "v-n2-0226": {"meaning_zh": "（量词）～双（鞋、袜）"},
    "v-n2-0243": {"meaning_zh": "那可不行啊，真糟糕"},
    "v-n2-0282": {"meaning_zh": "出发，开出（列车/航班）"},
    "v-n2-0290": {"meaning_zh": "犹豫，踌躇，迟疑"},
    "v-n2-0294": {"meaning_zh": "（接头）短～，短期～"},
    "v-n2-0295": {"meaning_zh": "（接尾）～团，～团体"},
    "v-n2-0302": {"meaning_zh": "请坐"},
    "v-n2-0305": {"meaning_zh": "请别客气，不必费心"},
    "v-n2-0311": {"meaning_zh": "送假名（汉字后标示活用/读音的假名）"},
    "v-n2-0338": {"meaning_zh": "请稍等"},
    "v-n2-0339": {"meaning_zh": "久等了"},
    "v-n2-0356": {"meaning_zh": "（量词）～天，～日（2日～10日等）"},
    "v-n2-0357": {"meaning_zh": "（接尾）在～之下"},
    "v-n2-0359": {"meaning_zh": "（接尾）～科，～学科，～类别"},
    "v-n2-0360": {"meaning_zh": "（接尾）～歌，～歌曲"},
    "v-n2-0363": {"meaning_zh": "（接头）外～，外国的～，外部的～"},
    "v-n2-0364": {"meaning_zh": "（接尾）～以外，～之外"},
    "v-n2-0387": {"meaning_zh": "涉及，关系到，参与"},
    "v-n2-0428": {"meaning_zh": "（接尾）容易～，动辄～"},
    "v-n2-0433": {"meaning_zh": "括号"},
    "v-n2-0443": {"meaning_zh": "霉，霉菌（发霉）"},
    "v-n2-0446": {"meaning_zh": "没关系，不要紧"},
    "v-n2-0461": {"meaning_zh": "（接尾）～刊（发行周期）"},
    "v-n2-0462": {"meaning_zh": "（接尾）～间，～期间"},
    "v-n2-0463": {"meaning_zh": "（量词）～卷，～册"},
    "v-n2-0464": {"meaning_zh": "（接尾）～馆（场馆、建筑）"},
    "v-n2-0475": {"meaning_zh": "官厅，政府机关，当局"},
    "v-n2-0485": {"meaning_zh": "汉和（汉字与日语对照词典等）"},
    "v-n2-0486": {"meaning_zh": "（接尾）～期，～时期"},
    "v-n2-0487": {"meaning_zh": "（接尾）～器，～器具，～设备"},
    "v-n2-0518": {"meaning_zh": "（量词）～行（文字行数）"},
    "v-n2-0519": {"meaning_zh": "（接尾）～业（行业类别）"},
    "v-n2-0522": {"meaning_zh": "（接头）共产～"},
    "v-n2-0531": {"meaning_zh": "（接尾）彻底做完～，～到底"},
    "v-n2-0532": {"meaning_zh": "（接尾）～断货，～用尽；～片"},
    "v-n2-0536": {"meaning_zh": "（接头）空～，空的～"},
    "v-n2-0571": {"meaning_zh": "（接尾）～家，～家族"},
    "v-n2-0572": {"meaning_zh": "（接尾）～形，～形状"},
    "v-n2-0605": {"meaning_zh": "（接头）现～，现任的～"},
    "v-n2-0621": {"meaning_zh": "（接头）小～，略微～"},
    "v-n2-0624": {"meaning_zh": "（量词）～所（学校）"},
    "v-n2-0625": {"meaning_zh": "（接尾）～港（港口）"},
    "v-n2-0659": {"meaning_zh": "红叶，秋叶变红"},
    "v-n2-0667": {"meaning_zh": "（接尾）～国（国家）"},
    "v-n2-0670": {"meaning_zh": "辛苦了（对下级或平辈的慰劳）"},
    "v-n2-0677": {"meaning_zh": "五十音，日语假名表"},
    "v-n2-0681": {"meaning_zh": "多谢款待（餐后致谢语）"},
    "v-n2-0682": {"meaning_zh": "彼此彼此，我才应该这么说"},
    "v-n2-0687": {"meaning_zh": "（接尾）每～，每隔～"},
    "v-n2-0704": {"meaning_zh": "（接头）今～，本～"},
    "v-n2-0712": {"meaning_zh": "（接头）再～，重新～"},
    "v-n2-0713": {"meaning_zh": "（接头）最～"},
    "v-n2-0742": {"meaning_zh": "打（伞），撑开（伞）"},
    "v-n2-0756": {"meaning_zh": "（接尾）～山（山名）"},
    "v-n2-0763": {"meaning_zh": "（接尾）～史（……的历史）"},
    "v-n2-0764": {"meaning_zh": "（接尾）～纸，～报纸"},
    "v-n2-0765": {"meaning_zh": "（接尾）～寺（寺庙名）"},
    "v-n2-0777": {"meaning_zh": "（量词）第～节课，第～小时"},
    "v-n2-0798": {"meaning_zh": "（接头）室～，房间～"},
    "v-n2-0799": {"meaning_zh": "（量词）～间（房间）"},
    "v-n2-0800": {"meaning_zh": "（接尾）～日，～天"},
    "v-n2-0802": {"meaning_zh": "湿气，潮气，湿度"},
    "v-n2-0822": {"meaning_zh": "（接尾）结束～，终于～"},
    "v-n2-0829": {"meaning_zh": "（接尾）～车（车辆类别）"},
    "v-n2-0831": {"meaning_zh": "（量词）～家（公司、社团）"},
    "v-n2-0847": {"meaning_zh": "（接尾）～手（从事某项工作/运动的人）"},
    "v-n2-0848": {"meaning_zh": "（接尾）～酒（酒类）"},
    "v-n2-0849": {"meaning_zh": "（接尾）～集（作品集、合集）"},
    "v-n2-0850": {"meaning_zh": "（接头）重～，重型～"},
    "v-n2-0863": {"meaning_zh": "（接尾）～流，～派，～风格"},
    "v-n2-0866": {"meaning_zh": "（接尾）～费，～费用"},
    "v-n2-0867": {"meaning_zh": "（接尾）～领，～领土"},
    "v-n2-0880": {"meaning_zh": "列岛，群岛"},
    "v-n2-0890": {"meaning_zh": "（接尾）～论，～理论"},
    "v-n2-0892": {"meaning_zh": "（接头）和～，日式的～"},
    "v-n2-0893": {"meaning_zh": "（量词）～只（鸟类、兔子）"},
    "v-n2-0894": {"meaning_zh": "日英（日语与英语对照）"},
    "v-n2-0895": {"meaning_zh": "（接头）我～，我们的～"},
    "v-n2-0912": {"meaning_zh": "（接头）次～，第二～"},
    "v-n2-0952": {"meaning_zh": "（接头）几～，若干～"},
    "v-n2-0961": {"meaning_zh": "（接尾）～第一（如日本第一）"},
    "v-n2-0973": {"meaning_zh": "我出门了（自谦语）"},
    "v-n2-0974": {"meaning_zh": "我出门了（出门告别语）"},
    "v-n2-1015": {"meaning_zh": "（接头）上～，外层～"},
    "v-n2-1019": {"meaning_zh": "英日（英语与日语对照）"},
    "v-n2-1026": {"meaning_zh": "（接尾）～园（公园、园地）"},
    "v-n2-1050": {"meaning_zh": "（量词）～头（大型动物）"},
    "v-n2-1051": {"meaning_zh": "（接尾）～等（等级、名次）"},
    "v-n2-1052": {"meaning_zh": "（接尾）～岛（岛屿名）"},
    "v-n2-1055": {"meaning_zh": "（接尾）～道（道路、技艺流派）"},
    "v-n2-1056": {"meaning_zh": "不客气，哪里哪里"},
    "v-n2-1069": {"meaning_zh": "值班，轮值"},
    "v-n2-1074": {"meaning_zh": "（接尾）按照～；～大街"},
    "v-n2-1075": {"meaning_zh": "恰好路过，顺路经过"},
    "v-n2-1086": {"meaning_zh": "（接尾）正要～，刚刚～"},
    "v-n2-1106": {"meaning_zh": "（接尾）～内，～以内"},
    "v-n2-1110": {"meaning_zh": "（接头）长～，长久的～"},
    "v-n2-1122": {"meaning_zh": "无论如何，毕竟，反正是"},
    "v-n2-1124": {"meaning_zh": "请务必，好歹，毕竟"},
    "v-n2-1137": {"meaning_zh": "（接尾）难以～，很难～"},
    "v-n2-1143": {"meaning_zh": "日期和时间"},
    "v-n2-1172": {"meaning_zh": "换乘，转车"},
    "v-n2-1174": {"meaning_zh": "迟缓的，慢吞吞的"},
    "v-n2-1197": {"meaning_zh": "初次见面，请多关照"},
    "v-n2-1221": {"meaning_zh": "语速快，快嘴"},
    "v-n2-1226": {"meaning_zh": "（接头）反～，反对～"},
    "v-n2-1237": {"meaning_zh": "（接尾）第～个"},
    "v-n2-1238": {"meaning_zh": "（接头）非～，不～"},
    "v-n2-1239": {"meaning_zh": "（接尾）～费，～费用"},
    "v-n2-1264": {"meaning_zh": "（接头）一～，整个～"},
    "v-n2-1284": {"meaning_zh": "（接尾）～病（疾病名称）"},
    "v-n2-1300": {"meaning_zh": "（接尾）～风，～风格，～式样"},
    "v-n2-1306": {"meaning_zh": "（接头）副～（副职、次要）"},
    "v-n2-1338": {"meaning_zh": "（接尾）隔了～（时间）之后"},
    "v-n2-1343": {"meaning_zh": "（接头）古～，旧～"},
    "v-n2-1344": {"meaning_zh": "故乡，老家"},
    "v-n2-1377": {"meaning_zh": "（量词）～遍，～次"},
    "v-n2-1382": {"meaning_zh": "（量词）～步（步数、进度）"},
    "v-n2-1383": {"meaning_zh": "（接尾）像～似的，容易～"},
    "v-n2-1384": {"meaning_zh": "（接尾）～的一方（用于比较）"},
    "v-n2-1385": {"meaning_zh": "（接头）防～，防止～"},
    "v-n2-1412": {"meaning_zh": "解开，松开（绳结等）"},
    "v-n2-1418": {"meaning_zh": "仅仅～，一点点～"},
    "v-n2-1422": {"meaning_zh": "（接头）每～"},
    "v-n2-1423": {"meaning_zh": "张数，枚数"},
    "v-n2-1442": {"meaning_zh": "眼皮，眼睑"},
    "v-n2-1451": {"meaning_zh": "（接头）未～，尚未～"},
    "v-n2-1463": {"meaning_zh": "（接尾）好像～，像～一样"},
    "v-n2-1479": {"meaning_zh": "（接头）民主～"},
    "v-n2-1489": {"meaning_zh": "（接头）名～，著名的～"},
    "v-n2-1500": {"meaning_zh": "闹钟；醒神"},
    "v-n2-1524": {"meaning_zh": "（接尾）拥有～的人"},
    "v-n2-1534": {"meaning_zh": "活动，聚会，庆典"},
    "v-n2-1536": {"meaning_zh": "（量词）～题（问题数）"},
    "v-n2-1538": {"meaning_zh": "（量词）～夜，～晚"},
    "v-n2-1597": {"meaning_zh": "喜悦，欢喜，庆贺"},
    "v-n2-1602": {"meaning_zh": "栏，栏目（报刊、表格）"},
    "v-n2-1636": {"meaning_zh": "（量词）～套（衣服）；第～名（抵达名次）"},
    "v-n2-1645": {"meaning_zh": "（接头）长～，超长～"},
    "v-n2-1646": {"meaning_zh": "（接尾）～厅（政府部门、机构）"},
    "v-n2-1647": {"meaning_zh": "（数词）～兆（一万亿）"},
    "v-n2-1648": {"meaning_zh": "（接尾）～长（首长、负责人）"},
    "v-n2-1649": {"meaning_zh": "（接尾）～簿，～本子"},
    "v-n2-1661": {"meaning_zh": "（接尾）～丁目（街区编号）"},
    "v-n2-1676": {"meaning_zh": "（量词）～封（信件、邮件）"},
    "v-n2-1683": {"meaning_zh": "（接尾）附带～，带有～"},
    "v-n2-1687": {"meaning_zh": "（接尾）持续～，接连不断～"},
    "v-n2-1701": {"meaning_zh": "（接尾）难以～，不方便～"},
    "v-n2-1706": {"meaning_zh": "（接头）低～"},
    "v-n2-1715": {"meaning_zh": "出入口"},
    "v-n2-1718": {"meaning_zh": "（量词）～滴（液体）"},
    "v-n2-1738": {"meaning_zh": "（量词）～分（分数）；～件（物品）"},

    # ==================== N1 ====================
    "v-n1-0017": {"meaning_zh": "（接头）已故的～"},
    "v-n1-0021": {"meaning_zh": "（接尾）～光，～光线"},
    "v-n1-0032": {"meaning_zh": "高原，台地"},
    "v-n1-0046": {"meaning_zh": "香料，调味料"},
    "v-n1-0055": {"meaning_zh": "公团，公共事业法人"},
    "v-n1-0066": {"meaning_zh": "公开募集，公开征集"},
    "v-n1-0071": {"meaning_zh": "公立，公办"},
    "v-n1-0097": {"meaning_zh": "（礼貌语）是，有，存在"},
    "v-n1-0100": {"meaning_zh": "过滤（水等）"},
    "v-n1-0156": {"meaning_zh": "财源，资金来源"},
    "v-n1-0201": {"meaning_zh": "正当中，最激烈的时候"},
    "v-n1-0210": {"meaning_zh": "拐走，绑架（孩子等）"},
    "v-n1-0228": {"meaning_zh": "妇产科"},
    "v-n1-0265": {"meaning_zh": "月费，每月学费"},
    "v-n1-0275": {"meaning_zh": "贬低，说坏话"},
    "v-n1-0336": {"meaning_zh": "（接尾）别说～，岂止～"},
    "v-n1-0352": {"meaning_zh": "止住，留住，停留在"},
    "v-n1-0357": {"meaning_zh": "阴沟，排水沟"},
    "v-n1-0376": {"meaning_zh": "鸟居（神社入口牌坊）"},
    "v-n1-0445": {"meaning_zh": "（接尾）～之类的，～什么的（口语）"},
    "v-n1-0478": {"meaning_zh": "主人，物主，守护神"},
    "v-n1-0498": {"meaning_zh": "贺年，拜年"},
    "v-n1-0504": {"meaning_zh": "年轮"},
    "v-n1-0520": {"meaning_zh": "刀刃，剑锋"},
    "v-n1-0521": {"meaning_zh": "（接尾）～派，～流派，～阵营"},
    "v-n1-0553": {"meaning_zh": "一眼；一瞥"},
    "v-n1-0558": {"meaning_zh": "一口气，一举"},
    "v-n1-0600": {"meaning_zh": "埋藏，掩埋，填满"},
    "v-n1-0639": {"meaning_zh": "（接尾）～营，由～经营"},
    "v-n1-0686": {"meaning_zh": "请客，做东（请吃晚饭等）"},
    "v-n1-0741": {"meaning_zh": "背（小孩等）"},
    "v-n1-0744": {"reading": "が", "meaning_zh": "自我，执念"},
    "v-n1-0746": {"meaning_zh": "（接尾）～界（领域、圈子）"},
    "v-n1-0747": {"meaning_zh": "（接尾）～街，～街区"},
    "v-n1-0775": {"meaning_zh": "街头，大街上"},
    "v-n1-0799": {"meaning_zh": "（量词）～画（汉字笔画数）"},
    "v-n1-0805": {"meaning_zh": "隔周，每隔一周"},
    "v-n1-0817": {"meaning_zh": "（接头）赊账～，挂账～"},
    "v-n1-0818": {"meaning_zh": "（接尾）～架，～挂钩；～到一半"},
    "v-n1-0825": {"meaning_zh": "占地方，体积庞大"},
    "v-n1-0827": {"meaning_zh": "分条书写，逐条列举"},
    "v-n1-0837": {"meaning_zh": "（接头）单～，一侧的～"},
    "v-n1-0895": {"meaning_zh": "惯例，传统习惯"},
    "v-n1-0908": {"meaning_zh": "观点，角度，立场"},
    "v-n1-0973": {"meaning_zh": "气风，风气，秉性"},
    "v-n1-0978": {"meaning_zh": "期末"},
    "v-n1-0981": {"meaning_zh": "规约，章程，规则"},
    "v-n1-1003": {"meaning_zh": "（接尾）～迷，～狂热爱好者"},
    "v-n1-1005": {"meaning_zh": "学科，课程"},
    "v-n1-1023": {"meaning_zh": "共存，共处"},
    "v-n1-1032": {"meaning_zh": "局限，限制在局部"},
    "v-n1-1042": {"meaning_zh": "（接尾）仅～，只～；自从～以后再没"},
    "v-n1-1051": {"meaning_zh": "近郊，市郊"},
    "v-n1-1068": {"meaning_zh": "签，彩票（抽签）"},
    "v-n1-1094": {"meaning_zh": "军服，军装"},
    "v-n1-1126": {"meaning_zh": "调任，转任"},
    "v-n1-1215": {"meaning_zh": "褪色，变淡，衰退"},
    "v-n1-1225": {"meaning_zh": "定做，定制"},
    "v-n1-1228": {"meaning_zh": "（接尾）寄给～，致～（信件收件人）"},
    "v-n1-1261": {"meaning_zh": "（接尾）合计～，组合～"},
    "v-n1-1285": {"meaning_zh": "移行，过渡，转移"},
    "v-n1-1292": {"meaning_zh": "依存，依赖，依靠"},
    "v-n1-1307": {"meaning_zh": "准快车（列车等级）"},
    "v-n1-1309": {"meaning_zh": "（接尾）～署（警署、税务署等机关）"},
    "v-n1-1310": {"meaning_zh": "（接尾）～症（病症）"},
    "v-n1-1312": {"meaning_zh": "（接尾）～小姐，～姑娘"},
    "v-n1-1315": {"meaning_zh": "城下，城堡周边地区"},
    "v-n1-1346": {"meaning_zh": "诸君，各位"},
    "v-n1-1366": {"meaning_zh": "指令，命令，指示"},
    "v-n1-1401": {"meaning_zh": "精华，精粹"},
    "v-n1-1414": {"meaning_zh": "舀，掬起（水等）"},
    "v-n1-1463": {"meaning_zh": "盛装，华服"},
    "v-n1-1478": {"meaning_zh": "整队，排成一行"},
    "v-n1-1504": {"meaning_zh": "先，优先；以前"},
    "v-n1-1541": {"meaning_zh": "大藏大臣，财政部长"},
    "v-n1-1560": {"meaning_zh": "素材，原材料"},
    "v-n1-1567": {"meaning_zh": "扭向一旁，置之不理"},
    "v-n1-1570": {"meaning_zh": "具备，拥有"},
    "v-n1-1577": {"meaning_zh": "雪橇"},
    "v-n1-1625": {"meaning_zh": "忍受，经受住，堪当"},
    "v-n1-1650": {"meaning_zh": "如果那样的话，要是……的话"},
    "v-n1-1654": {"meaning_zh": "如果是……的话"},
    "v-n1-1671": {"meaning_zh": "松弛，下垂，松懈"},
    "v-n1-1676": {"meaning_zh": "短歌（日本传统31音诗歌）"},
    "v-n1-1729": {"meaning_zh": "（接尾）～著（作者署名）"},
    "v-n1-1734": {"meaning_zh": "听觉"},
    "v-n1-1777": {"meaning_zh": "构造，结构，体格；装扮"},
    "v-n1-1782": {"meaning_zh": "前后一致，合乎逻辑（话语）"},
    "v-n1-1786": {"meaning_zh": "谨慎，恭敬，节制"},
    "v-n1-1793": {"meaning_zh": "角（动物的角），触角"},
    "v-n1-1798": {"meaning_zh": "闭上（眼睛）"},
    "v-n1-1799": {"meaning_zh": "坛子，罐子，花瓶"},
    "v-n1-1823": {"meaning_zh": "步数，招数；工序，麻烦"},
    "v-n1-1837": {"meaning_zh": "钢铁"},
    "v-n1-1885": {"meaning_zh": "日文，日语文章"},
    "v-n1-1887": {"meaning_zh": "（量词）～成（百分之十）"},
    "v-n1-1910": {"meaning_zh": "弹开，弹起；拨动"},
    "v-n1-1917": {"meaning_zh": "拍打，拂去，花光"},
    "v-n1-1932": {"meaning_zh": "真实，实情；诚意"},
    "v-n1-1983": {"meaning_zh": "主，主人，主要；主君"},
    "v-n1-1984": {"meaning_zh": "种类，品种；种子"},
    "v-n1-1986": {"meaning_zh": "（接尾）～宗（宗派、教派）"},
    "v-n1-2024": {"meaning_zh": "主体，主要部分"},
    "v-n1-2032": {"meaning_zh": "出生，诞生"},
    "v-n1-2034": {"meaning_zh": "午饭（口语）"},
    "v-n1-2084": {"meaning_zh": "牌子，标签，护身符，纸牌"},
    "v-n1-2152": {"meaning_zh": "边缘，边沿，镶边"},
    "v-n1-2153": {"meaning_zh": "谦逊，自谦"},
    "v-n1-2216": {"meaning_zh": "母国，祖国"},
    "v-n1-2219": {"meaning_zh": "（接头）晒干的～，干制～"},
    "v-n1-2221": {"meaning_zh": "晾晒的衣物"},
    "v-n1-2235": {"meaning_zh": "解开，松开，散开"},
    "v-n1-2258": {"meaning_zh": "（接头）我的～，私人的～"},
    "v-n1-2276": {"reading": "～まし", "meaning_zh": "（接尾）增加～，加量～"},
    "v-n1-2282": {"meaning_zh": "跨坐，跨越"},
    "v-n1-2296": {"meaning_zh": "（接尾）沾满～，浑身是～"},
    "v-n1-2305": {"meaning_zh": "正前方，近在眼前"},
    "v-n1-2308": {"meaning_zh": "（接尾）带有～风味，～感"},
    "v-n1-2354": {"meaning_zh": "民宿"},
    "v-n1-2399": {"meaning_zh": "眼神，目光"},
    "v-n1-2403": {"meaning_zh": "刻度，标度"},
    "v-n1-2410": {"meaning_zh": "（接尾）～网，～网络"},
    "v-n1-2429": {"meaning_zh": "目前，眼下，当前"},
    "v-n1-2432": {"meaning_zh": "受欢迎，受青睐"},
    "v-n1-2451": {"meaning_zh": "（接尾）～药，～药剂"},
    "v-n1-2470": {"meaning_zh": "（接尾）～油（油类）"},
    "v-n1-2493": {"meaning_zh": "漂洗，冲洗，漱口"},
    "v-n1-2524": {"meaning_zh": "贪婪的，贪心的"},
    "v-n1-2538": {"meaning_zh": "熬夜"},
    "v-n1-2542": {"meaning_zh": "（接尾）偏向～，靠近～"},
    "v-n1-2583": {"meaning_zh": "类，种类，同类"},
    "v-n1-2676": {"meaning_zh": "人影，人烟，有人在的迹象"},
    "v-n1-2683": {"meaning_zh": "女儿节，雏祭"},
    "v-n1-2687": {"meaning_zh": "太阳旗（日本国旗）"},
    "v-n1-2689": {"meaning_zh": "裂纹，裂缝（墙壁等）"},
}

GARBAGE_MARKERS = [
    "大叔腔",
    "澳大利亚人",
    "[化] 乙基",
    "[法] 孽息",
    "[地名]",
    "表示具体位置时",
    "的敬语形式",
    "助词，提示主题",
    "[小句",
    "[名詞]",
    "【動詞",
    "動詞基本形",
    "的复数",
    "的ing形式",
    "的过去式",
    "的过去分词",
]

EXACT_BAD_MEANINGS = {
    "是, 表示, 在",
    "日本人, 日语",
    "公众, 民众",
}

KANJI_RE = re.compile(r"[\u4e00-\u9fff]")
LATIN_RE = re.compile(r"[A-Za-z]")
EN_MORPH_NOTE_RE = re.compile(r"[（(][^）)]*(?:的复数(?:形式)?|的ing形式|的过去式|的过去分词|的第三人称)[^）)]*[）)]?")
VT_VI_RE = re.compile(r"\b(?:vt|vi)\.\s*")


def is_brackets_balanced(s: str) -> bool:
    pairs = [("(", ")"), ("（", "）"), ("[", "]"), ("【", "】")]
    for lo, hi in pairs:
        if s.count(lo) != s.count(hi):
            return False
    return True


def generic_clean_meaning(zh: str) -> str:
    s = zh.replace("\r\n", " ").replace("\n", " ").strip()
    s = EN_MORPH_NOTE_RE.sub("", s)
    s = VT_VI_RE.sub("", s)
    # Strip trailing dangling open parens/brackets from truncated glosses
    for lo, hi in [("(", ")"), ("（", "）"), ("[", "]"), ("【", "】")]:
        while s.count(lo) > s.count(hi):
            idx = s.rfind(lo)
            if idx >= 0:
                s = s[:idx].rstrip(" ,;，；、")
            else:
                break
        while s.count(hi) > s.count(lo):
            idx = s.find(hi)
            if idx >= 0:
                s = s[:idx] + s[idx + 1 :]
            else:
                break
    s = re.sub(r"\s{2,}", " ", s)
    s = s.strip(" ,;，；、")
    return s


def audit_entry(entry: dict) -> list[str]:
    issues: list[str] = []
    vid = str(entry.get("id", ""))
    rd = str(entry.get("reading", "")).strip()
    zh = str(entry.get("meaning_zh", "")).strip()

    if not zh:
        issues.append("empty_zh")
    else:
        if not KANJI_RE.search(zh):
            issues.append("no_cjk_zh")
        if "\n" in zh or "\r" in zh:
            issues.append("multiline_zh")
        if not is_brackets_balanced(zh):
            issues.append("unbalanced_brackets")
        for m in GARBAGE_MARKERS:
            if m in zh:
                issues.append(f"garbage:{m}")
                break
        if zh in EXACT_BAD_MEANINGS:
            issues.append(f"bad_exact:{zh}")
        if zh == "是的" and str(entry.get("surface", "")) not in ("そう", "そう; そうです"):
            issues.append("bad_exact:是的")
        if zh == "是，对" and str(entry.get("surface", "")) != "はい":
            issues.append("bad_exact:是，对")
        if zh == "餐，米饭" and str(entry.get("surface", "")) != "御飯":
            issues.append("bad_exact:餐，米饭")

    if not rd:
        issues.append("empty_reading")
    elif KANJI_RE.search(rd):
        issues.append("kanji_in_reading")
    elif LATIN_RE.search(rd):
        issues.append("latin_in_reading")

    return issues


def run_audit(check_only: bool = False) -> int:
    files = sorted(glob.glob(str(DATA_DIR / "vocab_n*.json")))
    total_entries = 0
    fixed_exact = 0
    fixed_generic = 0
    per_file_stats: list[str] = []
    samples_fixed: list[tuple[str, str, str, str]] = []
    remaining_issues: list[tuple[str, str, list[str]]] = []

    for fp in files:
        path = Path(fp)
        data = json.loads(path.read_text(encoding="utf-8"))
        file_fixed = 0
        for entry in data:
            total_entries += 1
            vid = str(entry.get("id", ""))
            orig_zh = str(entry.get("meaning_zh", ""))
            orig_rd = str(entry.get("reading", ""))
            changed = False

            if not check_only:
                if vid in EXACT_FIXES:
                    patch = EXACT_FIXES[vid]
                    for k, v in patch.items():
                        if str(entry.get(k, "")) != v:
                            entry[k] = v
                            changed = True
                    if changed:
                        fixed_exact += 1
                else:
                    cleaned = generic_clean_meaning(orig_zh)
                    if cleaned and cleaned != orig_zh:
                        entry["meaning_zh"] = cleaned
                        changed = True
                        fixed_generic += 1

                if changed:
                    file_fixed += 1
                    if len(samples_fixed) < 18:
                        samples_fixed.append((vid, str(entry.get("surface", "")), orig_zh[:32], str(entry.get("meaning_zh", ""))[:36]))

            post_issues = audit_entry(entry)
            if post_issues:
                remaining_issues.append((vid, str(entry.get("surface", "")), post_issues))

        if not check_only and file_fixed > 0:
            path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        per_file_stats.append(f"  {path.name}: {len(data)} entries, repaired={file_fixed}")

    print("=" * 72)
    print(f"VOCAB ALIGNMENT AUDIT SUMMARY ({'CHECK-ONLY' if check_only else 'REPAIR + VERIFY'})")
    print("=" * 72)
    print(f"Total entries scanned : {total_entries}")
    for line in per_file_stats:
        print(line)
    if not check_only:
        print(f"Exact curated repairs : {fixed_exact}")
        print(f"Generic clean repairs : {fixed_generic}")
        print(f"Total repaired entries: {fixed_exact + fixed_generic}")
        if samples_fixed:
            print("\nSample Repairs:")
            for vid, surf, old_s, new_s in samples_fixed:
                print(f"  {vid} ({surf}): '{old_s}' -> '{new_s}'")
    print(f"\nRemaining defects     : {len(remaining_issues)}")
    for vid, surf, iss in remaining_issues[:25]:
        print(f"  [DEFECT] {vid} ({surf}): {iss}")

    if total_entries != 7972:
        print(f"[ERROR] Expected 7972 entries, got {total_entries}")
        return 1
    if remaining_issues:
        return 1
    print("\n[ALL 7,972 VOCAB ENTRIES ALIGNED & CLEAN]")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Audit and clean JLPT N5-N1 vocabulary JSON alignment.")
    parser.add_argument("--check", action="store_true", help="Check only without modifying files.")
    args = parser.parse_args()
    return run_audit(check_only=args.check)


if __name__ == "__main__":
    sys.exit(main())
