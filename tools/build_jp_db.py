# -*- coding: utf-8 -*-
"""
Offline JLPT N5-N1 Japanese Knowledge Base Builder for 千言塔 (SEN // TOWER, Godot 4.8).
Reads approved offline source snapshots and writes structured
JSON assets under res://data/.
"""

import csv
import json
import os
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT / "data"
DATA_DIR.mkdir(parents=True, exist_ok=True)

TITTY_DATA = Path(os.environ.get("TITTY_DATA_DIR", "data"))
OLD_SENTENCES = Path(os.environ.get("OLD_SENTENCES_PATH", "data/sentences.json"))


def write_json(name: str, payload) -> None:
    out = DATA_DIR / name
    with open(out, "w", encoding="utf-8") as f:
        json.dump(payload, f, ensure_ascii=False, indent=2)
    size_kb = out.stat().st_size / 1024
    print(f"[OK] {name}: {len(payload) if isinstance(payload, list) else len(payload.keys())} entries ({size_kb:.1f} KB)")


def build_kana():
    basic_pairs = [
        ("あ", "ア", "a", "a", "安的草书，像少女鞠躬"),
        ("い", "イ", "i", "i", "以的简化，两条弧线"),
        ("う", "ウ", "u", "u", "宇的顶部，像耳朵侧影"),
        ("え", "エ", "e", "e", "衣的草书，一笔连写"),
        ("お", "オ", "o", "o", "於的草书，带一点尾钩"),
        ("か", "カ", "ka", "k", "加的草书，右下一笔"),
        ("き", "キ", "ki", "k", "幾的简化，像钥匙形状"),
        ("く", "ク", "ku", "k", "久的简化，像鸟嘴"),
        ("け", "ケ", "ke", "k", "計的草书，一竖一横弯"),
        ("こ", "コ", "ko", "k", "己的简化，上下两横"),
        ("さ", "サ", "sa", "s", "左的草书，和き少一横"),
        ("し", "シ", "shi", "s", "之的草书，像鱼钩"),
        ("す", "ス", "su", "s", "寸的草书，打圈向下"),
        ("せ", "セ", "se", "s", "世的简化，横折竖勾"),
        ("そ", "ソ", "so", "s", "曾的草书，Z形弯曲"),
        ("た", "タ", "ta", "t", "太的简化，左十右二"),
        ("ち", "チ", "chi", "t", "知的简化，像数字5"),
        ("つ", "ツ", "tsu", "t", "川的草书，海浪弧线"),
        ("て", "テ", "te", "t", "天的简化，单手抚弧"),
        ("と", "ト", "to", "t", "止的草书，像脚趾"),
        ("な", "ナ", "na", "n", "奈的简化，右上带点"),
        ("に", "ニ", "ni", "n", "仁的草书，竖加两横"),
        ("ぬ", "ヌ", "nu", "n", "奴的草书，末尾打结"),
        ("ね", "ネ", "ne", "n", "祢的草书，像猫蜷尾"),
        ("の", "ノ", "no", "n", "乃的草书，圆满一圈"),
        ("は", "ハ", "ha", "h", "波的草书，像哈哈笑"),
        ("ひ", "ヒ", "hi", "h", "比的草书，U形开口"),
        ("ふ", "フ", "fu", "h", "不的草书，三点成峰"),
        ("へ", "ヘ", "he", "h", "部的偏旁，像小山坡"),
        ("ほ", "ホ", "ho", "h", "保的草书，比は多一横"),
        ("ま", "マ", "ma", "m", "末的草书，两横一结"),
        ("み", "ミ", "mi", "m", "美的草书，像21连笔"),
        ("む", "ム", "mu", "m", "武的草书，打圈带点"),
        ("め", "メ", "me", "m", "女の草书，没有尾结"),
        ("も", "モ", "mo", "m", "毛的草书，一弯两横"),
        ("や", "ヤ", "ya", "y", "也的草书，飞燕掠空"),
        ("ゆ", "ユ", "yu", "y", "由的草书，水中游鱼"),
        ("よ", "ヨ", "yo", "y", "与的草书，一横一结"),
        ("ら", "ラ", "ra", "r", "良的草书，像数字5变体"),
        ("り", "リ", "ri", "r", "利的右旁，两竖轻扬"),
        ("る", "ル", "ru", "r", "留的草书，末尾回旋"),
        ("れ", "レ", "re", "r", "礼的草书，外弯收尾"),
        ("ろ", "ロ", "ro", "r", "呂的草书，不打圈"),
        ("わ", "ワ", "wa", "w", "和的草书，大圆包容"),
        ("を", "ヲ", "wo", "w", "遠的草书，宾格助词专用"),
        ("ん", "ン", "n", "n", "无的草书，鼻音收束"),
    ]
    basic = [
        {"hira": h, "kata": k, "romaji": r, "row": row, "mnemonic": m, "group": "basic"}
        for h, k, r, row, m in basic_pairs
    ]

    dakuten_pairs = [
        ("が", "ガ", "ga", "か", "゛"), ("ぎ", "ギ", "gi", "き", "゛"), ("ぐ", "グ", "gu", "く", "゛"),
        ("げ", "ゲ", "ge", "け", "゛"), ("ご", "ゴ", "go", "こ", "゛"),
        ("ざ", "ザ", "za", "さ", "゛"), ("じ", "ジ", "ji", "し", "゛"), ("ず", "ズ", "zu", "す", "゛"),
        ("ぜ", "ゼ", "ze", "せ", "゛"), ("ぞ", "ゾ", "zo", "そ", "゛"),
        ("だ", "ダ", "da", "た", "゛"), ("ぢ", "ヂ", "ji(di)", "ち", "゛"), ("づ", "ヅ", "zu(du)", "つ", "゛"),
        ("で", "デ", "de", "て", "゛"), ("ど", "ド", "do", "と", "゛"),
        ("ば", "バ", "ba", "は", "゛"), ("び", "ビ", "bi", "ひ", "゛"), ("ぶ", "ブ", "bu", "ふ", "゛"),
        ("べ", "ベ", "be", "へ", "゛"), ("ぼ", "ボ", "bo", "ほ", "゛"),
        ("ぱ", "パ", "pa", "は", "゜"), ("ぴ", "ピ", "pi", "ひ", "゜"), ("ぷ", "プ", "pu", "ふ", "゜"),
        ("ぺ", "ペ", "pe", "へ", "゜"), ("ぽ", "ポ", "po", "ほ", "゜"),
    ]
    dakuten = [
        {"hira": h, "kata": k, "romaji": r, "base": b, "mark": mk, "group": "handakuten" if mk == "゜" else "dakuten"}
        for h, k, r, b, mk in dakuten_pairs
    ]

    yoon_pairs = [
        ("きゃ", "キャ", "kya", "き", "ゃ"), ("きゅ", "キュ", "kyu", "き", "ゅ"), ("きょ", "キョ", "kyo", "き", "ょ"),
        ("しゃ", "シャ", "sha", "し", "ゃ"), ("しゅ", "シュ", "shu", "し", "ゅ"), ("しょ", "ショ", "sho", "し", "ょ"),
        ("ちゃ", "チャ", "cha", "ち", "ゃ"), ("ちゅ", "チュ", "chu", "ち", "ゅ"), ("ちょ", "チョ", "cho", "ち", "ょ"),
        ("にゃ", "ニャ", "nya", "に", "ゃ"), ("にゅ", "ニュ", "nyu", "に", "ゅ"), ("にょ", "ニョ", "nyo", "に", "ょ"),
        ("ひゃ", "ヒャ", "hya", "ひ", "ゃ"), ("ひゅ", "ヒュ", "hyu", "ひ", "ゅ"), ("ひょ", "ヒョ", "hyo", "ひ", "ょ"),
        ("みゃ", "ミャ", "mya", "み", "ゃ"), ("みゅ", "ミュ", "myu", "み", "ゅ"), ("みょ", "ミョ", "myo", "み", "ょ"),
        ("りゃ", "リャ", "rya", "り", "ゃ"), ("りゅ", "リュ", "ryu", "り", "ゅ"), ("りょ", "リョ", "ryo", "り", "ょ"),
        ("ぎゃ", "ギャ", "gya", "ぎ", "ゃ"), ("ぎゅ", "ギュ", "gyu", "ぎ", "ゅ"), ("ぎょ", "ギョ", "gyo", "ぎ", "ょ"),
        ("じゃ", "ジャ", "ja", "じ", "ゃ"), ("じゅ", "ジュ", "ju", "じ", "ゅ"), ("じょ", "ジョ", "jo", "じ", "ょ"),
        ("びゃ", "ビャ", "bya", "び", "ゃ"), ("びゅ", "ビュ", "byu", "び", "ゅ"), ("びょ", "ビョ", "byo", "び", "ょ"),
        ("ぴゃ", "ピャ", "pya", "ぴ", "ゃ"), ("ぴゅ", "ピュ", "pyu", "ぴ", "ゅ"), ("ぴょ", "ピョ", "pyo", "ぴ", "ょ"),
        ("ぢゃ", "ヂャ", "ja", "ぢ", "ゃ"), ("ぢゅ", "ヂュ", "ju", "ぢ", "ゅ"), ("ぢょ", "ヂョ", "jo", "ぢ", "ょ"),
    ]
    yoon = [
        {"hira": h, "kata": k, "romaji": r, "base": b, "small": s, "group": "yoon"}
        for h, k, r, b, s in yoon_pairs
    ]

    # 24 Tokyo pitch-accent minimal pairs (exact L/H pattern + pitch nucleus)
    pitch_pairs = [
        {"id": "p01", "word": "雨", "reading": "あめ", "mora": ["あ", "め"], "pitch_pattern": ["H", "L"], "pitch_nucleus": 1, "meaning": "雨（rain）", "pair_word": "飴", "pair_pattern": ["L", "H"], "audio_hint": "首拍高扬后骤降（頭高型①）", "example": "雨が降っています。"},
        {"id": "p02", "word": "飴", "reading": "あめ", "mora": ["あ", "め"], "pitch_pattern": ["L", "H"], "pitch_nucleus": 0, "meaning": "糖果（candy）", "pair_word": "雨", "pair_pattern": ["H", "L"], "audio_hint": "低起高平不降（平板型⓪）", "example": "甘い飴を食べる。"},
        {"id": "p03", "word": "箸", "reading": "はし", "mora": ["は", "し"], "pitch_pattern": ["H", "L"], "pitch_nucleus": 1, "meaning": "筷子（chopsticks）", "pair_word": "橋", "pair_pattern": ["L", "H"], "audio_hint": "首拍重高，第二拍落下（①型）", "example": "お箸で食べます。"},
        {"id": "p04", "word": "橋", "reading": "はし", "mora": ["は", "し"], "pitch_pattern": ["L", "H"], "pitch_nucleus": 2, "meaning": "桥（bridge）", "pair_word": "箸", "pair_pattern": ["H", "L"], "audio_hint": "低起升至末拍（接が下降，②型）", "example": "橋を渡ります。"},
        {"id": "p05", "word": "端", "reading": "はし", "mora": ["は", "し"], "pitch_pattern": ["L", "H"], "pitch_nucleus": 0, "meaning": "边缘/一端（edge）", "pair_word": "橋", "pair_pattern": ["L", "H"], "audio_hint": "平板不降，接助词继续高平（⓪型）", "example": "道の端を歩く。"},
        {"id": "p06", "word": "鮭", "reading": "さけ", "mora": ["さ", "け"], "pitch_pattern": ["H", "L"], "pitch_nucleus": 1, "meaning": "三文鱼（salmon）", "pair_word": "酒", "pair_pattern": ["L", "H"], "audio_hint": "首拍高起下落（①型）", "example": "焼き鮭定食。"},
        {"id": "p07", "word": "酒", "reading": "さけ", "mora": ["さ", "け"], "pitch_pattern": ["L", "H"], "pitch_nucleus": 0, "meaning": "酒（sake）", "pair_word": "鮭", "pair_pattern": ["H", "L"], "audio_hint": "低起平升（⓪型）", "example": "お酒は控えめに。"},
        {"id": "p08", "word": "柿", "reading": "かき", "mora": ["か", "き"], "pitch_pattern": ["L", "H"], "pitch_nucleus": 0, "meaning": "柿子（persimmon）", "pair_word": "牡蠣", "pair_pattern": ["H", "L"], "audio_hint": "低起平升（⓪型）", "example": "秋は柿が美味しい。"},
        {"id": "p09", "word": "牡蠣", "reading": "かき", "mora": ["か", "き"], "pitch_pattern": ["H", "L"], "pitch_nucleus": 1, "meaning": "牡蛎（oyster）", "pair_word": "柿", "pair_pattern": ["L", "H"], "audio_hint": "首拍高降（①型）", "example": "広島の牡蠣。"},
        {"id": "p10", "word": "雲", "reading": "くも", "mora": ["く", "も"], "pitch_pattern": ["H", "L"], "pitch_nucleus": 1, "meaning": "云（cloud）", "pair_word": "蜘蛛", "pair_pattern": ["L", "H"], "audio_hint": "首拍高降（①型）", "example": "白い雲が浮かぶ。"},
        {"id": "p11", "word": "蜘蛛", "reading": "くも", "mora": ["く", "も"], "pitch_pattern": ["L", "H"], "pitch_nucleus": 0, "meaning": "蜘蛛（spider）", "pair_word": "雲", "pair_pattern": ["H", "L"], "audio_hint": "低起高平（⓪型）", "example": "蜘蛛の巣がある。"},
        {"id": "p12", "word": "神", "reading": "かみ", "mora": ["か", "み"], "pitch_pattern": ["H", "L"], "pitch_nucleus": 1, "meaning": "神明（kami）", "pair_word": "紙", "pair_pattern": ["L", "H"], "audio_hint": "首拍高降（①型）", "example": "神様に祈る。"},
        {"id": "p13", "word": "紙", "reading": "かみ", "mora": ["か", "み"], "pitch_pattern": ["L", "H"], "pitch_nucleus": 2, "meaning": "纸张（paper）", "pair_word": "神", "pair_pattern": ["H", "L"], "audio_hint": "尾高型②（接が时下降）", "example": "紙に名前を書く。"},
        {"id": "p14", "word": "今", "reading": "いま", "mora": ["い", "ま"], "pitch_pattern": ["H", "L"], "pitch_nucleus": 1, "meaning": "现在（now）", "pair_word": "居間", "pair_pattern": ["L", "H"], "audio_hint": "首拍高降（①型）", "example": "今すぐ行きます。"},
        {"id": "p15", "word": "居間", "reading": "いま", "mora": ["い", "ま"], "pitch_pattern": ["L", "H"], "pitch_nucleus": 2, "meaning": "起居室（living room）", "pair_word": "今", "pair_pattern": ["H", "L"], "audio_hint": "低起升至末拍（②型）", "example": "居間で休む。"},
        {"id": "p16", "word": "花", "reading": "はな", "mora": ["は", "な"], "pitch_pattern": ["L", "H"], "pitch_nucleus": 2, "meaning": "花（flower）", "pair_word": "鼻", "pair_pattern": ["L", "H"], "audio_hint": "尾高②（花が → 低高低）", "example": "桜の花が咲いた。"},
        {"id": "p17", "word": "桜", "reading": "さくら", "mora": ["さ", "く", "ら"], "pitch_pattern": ["L", "H", "H"], "pitch_nucleus": 0, "meaning": "樱花（cherry blossom）", "pair_word": "心", "pair_pattern": ["L", "H", "L"], "audio_hint": "三拍低起高平（⓪型）", "example": "桜が満開です。"},
        {"id": "p18", "word": "心", "reading": "こころ", "mora": ["こ", "こ", "ろ"], "pitch_pattern": ["L", "H", "L"], "pitch_nucleus": 2, "meaning": "心/内心（heart）", "pair_word": "桜", "pair_pattern": ["L", "H", "H"], "audio_hint": "中高型②：低→高→低", "example": "心が温まる。"},
        {"id": "p19", "word": "命", "reading": "いのち", "mora": ["い", "の", "ち"], "pitch_pattern": ["H", "L", "L"], "pitch_nucleus": 1, "meaning": "生命（life）", "pair_word": "心", "pair_pattern": ["L", "H", "L"], "audio_hint": "头高①：高→低→低", "example": "命を大切にする。"},
        {"id": "p20", "word": "言葉", "reading": "ことば", "mora": ["こ", "と", "ば"], "pitch_pattern": ["L", "H", "H"], "pitch_nucleus": 3, "meaning": "语言/话语（word）", "pair_word": "卵", "pair_pattern": ["L", "H", "L"], "audio_hint": "尾高③：低→高→高（助词降）", "example": "優しい言葉をかける。"},
        {"id": "p21", "word": "卵", "reading": "たまご", "mora": ["た", "ま", "ご"], "pitch_pattern": ["L", "H", "L"], "pitch_nucleus": 2, "meaning": "鸡蛋（egg）", "pair_word": "言葉", "pair_pattern": ["L", "H", "H"], "audio_hint": "中高②：低→高→低", "example": "卵を二つ買う。"},
        {"id": "p22", "word": "電車", "reading": "でんしゃ", "mora": ["で", "ん", "しゃ"], "pitch_pattern": ["L", "H", "H"], "pitch_nucleus": 0, "meaning": "电车（train）", "pair_word": "天気", "pair_pattern": ["H", "L", "L"], "audio_hint": "平板⓪：低→高→高", "example": "電車で通学する。"},
        {"id": "p23", "word": "天気", "reading": "てんき", "mora": ["て", "ん", "き"], "pitch_pattern": ["H", "L", "L"], "pitch_nucleus": 1, "meaning": "天气（weather）", "pair_word": "電車", "pair_pattern": ["L", "H", "H"], "audio_hint": "头高①：高→低→低", "example": "今日はいい天気だ。"},
        {"id": "p24", "word": "日本", "reading": "にほん", "mora": ["に", "ほ", "ん"], "pitch_pattern": ["L", "H", "L"], "pitch_nucleus": 2, "meaning": "日本（Japan）", "pair_word": "桜", "pair_pattern": ["L", "H", "H"], "audio_hint": "中高②：低→高→低", "example": "日本へ旅行したい。"},
    ]

    payload = {
        "basic": basic,
        "dakuten": dakuten,
        "yoon": yoon,
        "pitch_pairs": pitch_pairs,
    }
    write_json("kana.json", payload)


# High-frequency N5 Chinese glosses (covers top 135+ entries sorted in n5.csv)
N5_ZH_GLOSS = {
    "ああ": "啊！哦！（感叹）",
    "会う": "见面；遇见",
    "青": "蓝色；青色",
    "青い": "蓝色的；青的",
    "赤": "红色",
    "赤い": "红色的",
    "明るい": "明亮的；开朗的",
    "秋": "秋天",
    "開く": "开；打开（自动）",
    "開ける": "打开（他动）",
    "上げる": "举起；提高；给",
    "朝": "早上；早晨",
    "朝御飯": "早饭；早餐",
    "明後日": "后天",
    "足; 脚": "脚；腿",
    "明日": "明天",
    "あそこ": "那里；那儿",
    "遊ぶ": "玩耍；游玩",
    "暖かい": "温暖的；暖和的",
    "頭": "头；脑袋",
    "新しい": "新的",
    "あちら": "那边；那位（礼貌）",
    "暑い": "炎热的（天气）",
    "熱い": "烫的；热的（物体）",
    "厚い": "厚的；深厚的",
    "あっち": "那边（口语）",
    "後": "之后；后面",
    "あなた": "你；您",
    "兄": "（我的）哥哥",
    "姉": "（我的）姐姐",
    "アパート": "公寓",
    "あの": "那个；请问",
    "浴びる": "淋浴；沐浴",
    "危ない": "危险的",
    "甘い": "甜的；天真的",
    "余り": "不太…；剩余",
    "雨": "雨",
    "飴": "糖果",
    "洗う": "洗；清洗",
    "在る": "有；存在（无生命）",
    "有る": "有；存在",
    "歩く": "步行；走路",
    "あれ": "那个（远处）",
    "いい; よい": "好的",
    "いいえ": "不；不是",
    "言う": "说；讲",
    "家": "家；房子",
    "いかが": "如何；怎样（礼貌）",
    "行く": "去；前往",
    "いくつ": "几个；多大",
    "いくら": "多少钱",
    "池": "池塘",
    "医者": "医生",
    "椅子": "椅子",
    "忙しい": "忙碌的",
    "痛い": "疼；痛的",
    "一": "一",
    "一日": "一天；一日",
    "一番": "最；第一",
    "いつ": "什么时候",
    "五日": "五天；五号",
    "一緒": "一起；一同",
    "五つ": "五个",
    "いつも": "总是；经常",
    "犬": "狗",
    "今": "现在",
    "意味": "意思；意义",
    "妹": "（我的）妹妹",
    "嫌": "讨厌；不情愿",
    "入口": "入口",
    "居る": "在；有（有生命）",
    "要る": "需要",
    "入れる": "放入；装入",
    "色": "颜色",
    "色々": "各种各样",
    "上": "上面；上方",
    "後ろ": "后面；背后",
    "薄い": "薄的；淡的",
    "歌": "歌曲",
    "歌う": "唱歌",
    "うち": "家；我方",
    "生まれる": "出生",
    "海": "大海；海边",
    "売る": "卖；出售",
    "うるさい": "吵闹的；烦人的",
    "上着": "外套；上衣",
    "絵": "画；图画",
    "映画": "电影",
    "映画館": "电影院",
    "英語": "英语",
    "ええ": "嗯；是的",
    "駅": "车站",
    "エレベーター": "电梯",
    "～円": "～日元",
    "鉛筆": "铅笔",
    "お～": "（接头敬语）贵～",
    "美味しい": "好吃的；美味的",
    "多い": "多的",
    "大きい": "大的",
    "大きな": "大的（连体）",
    "大勢": "很多人",
    "お母さん": "妈妈；母亲",
    "お菓子": "点心；零食",
    "お金": "钱；金钱",
    "起きる": "起床；发生",
    "置く": "放；放置",
    "奥さん": "夫人；太太",
    "お酒": "酒；日本酒",
    "お皿": "盘子；碟子",
    "伯父; 叔父さん": "叔叔；伯父；大叔",
    "おじいさん": "爷爷；老爷爷",
    "教える": "教；告诉",
    "押す": "推；按；盖章",
    "遅い": "慢的；迟的",
    "お茶": "茶；绿茶",
    "お手洗い": "洗手间；厕所",
    "お父さん": "爸爸；父亲",
    "弟": "（我的）弟弟",
    "男": "男人；男性",
    "男の子": "男孩",
    "一昨日": "前天",
    "おととし": "前年",
    "大人": "大人；成年人",
    "お腹": "肚子；腹部",
    "同じ": "相同的；一样",
    "お兄さん": "哥哥（敬称）",
    "お姉さん": "姐姐（敬称）",
    "伯母さん; 叔母さん": "阿姨；伯母；姑姑",
    "おばあさん": "奶奶；老奶奶",
    "お風呂": "澡堂；泡澡",
    "お弁当": "便当；盒饭",
    "覚える": "记住；背诵",
    "おまわりさん": "警察叔叔",
    "重い": "重的；严重的",
    "面白い": "有趣的；有意思",
}


def build_vocab(zh_extra_map: dict | None = None):
    zh_map = dict(N5_ZH_GLOSS)
    if zh_extra_map:
        for k, v in zh_extra_map.items():
            zh_map.setdefault(k, v)
    total = 0
    zh_hit = 0
    for lv in ["n5", "n4", "n3", "n2", "n1"]:
        src = TITTY_DATA / f"{lv}.csv"
        items = []
        seen = set()
        with open(src, encoding="utf-8-sig", newline="") as f:
            reader = csv.DictReader(f)
            for idx, row in enumerate(reader):
                surface = (row.get("expression") or "").strip()
                reading = (row.get("reading") or "").strip()
                en_meaning = (row.get("meaning") or "").strip()
                tags = (row.get("tags") or "").strip()
                if not surface:
                    continue
                key = (surface, reading)
                if key in seen:
                    continue
                seen.add(key)
                # Look up Chinese gloss by full surface or first semicolon variant
                zh = zh_map.get(surface, "")
                if not zh and ";" in surface:
                    zh = zh_map.get(surface.split(";")[0].strip(), "")
                if zh:
                    zh_hit += 1
                    meaning = f"{zh} · {en_meaning}" if en_meaning else zh
                else:
                    meaning = en_meaning
                bucket = (idx % 6) + 1
                items.append({
                    "id": f"v-{lv}-{len(items)+1:04d}",
                    "surface": surface,
                    "reading": reading if reading else surface,
                    "level": lv.upper(),
                    "meaning": meaning,
                    "meaning_zh": zh,
                    "meaning_en": en_meaning,
                    "tags": tags,
                    "bucket": bucket,
                })
        write_json(f"vocab_{lv}.json", items)
        total += len(items)
    print(f"[TOTAL VOCAB] {total} entries across N5-N1 (Chinese glossed: {zh_hit})")


def infer_connection_type(conn: str) -> str:
    if not conn:
        return "general"
    has_v = ("动词" in conn or "た形" in conn or "て形" in conn or "辞书形" in conn or "ない形" in conn or "ます" in conn)
    has_n = ("名词" in conn)
    has_a = ("形容词" in conn)
    if has_v and has_n:
        return "noun_or_verb"
    if "て形" in conn:
        return "verb_te"
    if "た形" in conn:
        return "verb_ta"
    if "ない形" in conn:
        return "verb_nai"
    if "辞书形" in conn:
        return "verb_dict"
    if "ます" in conn:
        return "verb_masu"
    if has_v:
        return "verb_general"
    if has_a:
        return "adjective"
    if has_n:
        return "noun"
    return "general"


def infer_register(lv: str, g: str, exp: str) -> str:
    if any(k in exp for k in ("书面", "正式", "生硬", "论文", "公文", "敬语", "自谦", "尊他")):
        return "formal"
    if any(k in exp for k in ("口语", "朋友", "随便", "日常", "感叹")):
        return "casual"
    if lv in ("N1", "N2"):
        return "written"
    return "neutral"


def build_grammar():
    total = 0
    for lv in ["n5", "n4", "n3", "n2", "n1"]:
        src = TITTY_DATA / f"grammar_{lv}.json"
        with open(src, encoding="utf-8-sig") as f:
            raw = json.load(f)
        out = []
        pool_forms = [r.get("g", "") for r in raw if r.get("g")]
        for idx, item in enumerate(raw):
            g = (item.get("g") or "").strip()
            c = (item.get("c") or "").strip()
            e = (item.get("e") or "").strip()
            j = (item.get("j") or "").strip()
            z = (item.get("z") or "").strip()
            if not g:
                continue
            ctype = infer_connection_type(c)
            reg = infer_register(lv.upper(), g, e)
            # Pick 3 deterministic distractors from same level
            distractors = []
            for offset in (7, 19, 31, 43, 59):
                cand = pool_forms[(idx + offset) % len(pool_forms)]
                if cand != g and cand not in distractors:
                    distractors.append(cand)
                if len(distractors) >= 3:
                    break
            out.append({
                "id": f"g-{lv}-{idx+1:03d}",
                "level": lv.upper(),
                "pattern": g,
                "connection": c,
                "connection_type": ctype,
                "register": reg,
                "meaning": e,
                "example_jp": j,
                "example_zh": z,
                "distractors": distractors,
                "bucket": (idx % 6) + 1,
            })
        write_json(f"grammar_{lv}.json", out)
        total += len(out)
    print(f"[TOTAL GRAMMAR] {total} entries across N5-N1")


def build_verbs_core():
    # >= 185 curated core verbs & adjectives covering ALL conjugation types N5 -> N1
    rows = [
        # --- N5 Godan (all 9 rows + iku exception) ---
        ("買う", "かう", "godan", "N5", "买"),
        ("会う", "あう", "godan", "N5", "见面"),
        ("歌う", "うたう", "godan", "N5", "唱歌"),
        ("言う", "いう", "godan", "N5", "说"),
        ("使う", "つかう", "godan", "N5", "使用"),
        ("洗う", "あらう", "godan", "N5", "洗"),
        ("待つ", "まつ", "godan", "N5", "等待"),
        ("立つ", "たつ", "godan", "N5", "站立"),
        ("持つ", "もつ", "godan", "N5", "持有"),
        ("勝つ", "かつ", "godan", "N5", "获胜"),
        ("取る", "とる", "godan", "N5", "拿取"),
        ("乗る", "のる", "godan", "N5", "乘坐"),
        ("帰る", "かえる", "godan", "N5", "回家（假一段）"),
        ("入る", "はいる", "godan", "N5", "进入（假一段）"),
        ("切る", "きる", "godan", "N5", "切（假一段）"),
        ("走る", "はしる", "godan", "N5", "奔跑（假一段）"),
        ("知る", "しる", "godan", "N5", "知道（假一段）"),
        ("売る", "うる", "godan", "N5", "卖"),
        ("降る", "ふる", "godan", "N5", "下（雨雪）"),
        ("座る", "すわる", "godan", "N5", "坐"),
        ("作る", "つくる", "godan", "N5", "制作"),
        ("書く", "かく", "godan", "N5", "写"),
        ("聞く", "きく", "godan", "N5", "听/问"),
        ("歩く", "あるく", "godan", "N5", "步行"),
        ("働く", "はたらく", "godan", "N5", "工作"),
        ("引く", "ひく", "godan", "N5", "拉"),
        ("咲く", "さく", "godan", "N5", "开花"),
        ("置く", "おく", "godan", "N5", "放置"),
        ("行く", "いく", "godan_iku", "N5", "去（促音例外）"),
        ("泳ぐ", "およぐ", "godan", "N5", "游泳"),
        ("脱ぐ", "ぬぐ", "godan", "N5", "脱掉"),
        ("急ぐ", "いそぐ", "godan", "N5", "赶快"),
        ("読む", "よむ", "godan", "N5", "读"),
        ("飲む", "のむ", "godan", "N5", "喝"),
        ("休む", "やすむ", "godan", "N5", "休息"),
        ("住む", "すむ", "godan", "N5", "居住"),
        ("頼む", "たのむ", "godan", "N5", "拜托"),
        ("遊ぶ", "あそぶ", "godan", "N5", "玩耍"),
        ("呼ぶ", "よぶ", "godan", "N5", "呼叫"),
        ("飛ぶ", "とぶ", "godan", "N5", "飞"),
        ("死ぬ", "しぬ", "godan", "N5", "死（唯一ぬ行五段）"),
        ("話す", "はなす", "godan", "N5", "说话"),
        ("出す", "だす", "godan", "N5", "拿出"),
        ("貸す", "かす", "godan", "N5", "借出"),
        ("押す", "おす", "godan", "N5", "推"),
        ("消す", "けす", "godan", "N5", "关掉/擦除"),
        ("返す", "かえす", "godan", "N5", "归还"),
        ("渡す", "わたす", "godan", "N5", "递交"),
        # --- N5 Ichidan ---
        ("食べる", "たべる", "ichidan", "N5", "吃"),
        ("見る", "みる", "ichidan", "N5", "看"),
        ("起きる", "おきる", "ichidan", "N5", "起床"),
        ("寝る", "ねる", "ichidan", "N5", "睡觉"),
        ("開ける", "あける", "ichidan", "N5", "打开"),
        ("閉める", "しめる", "ichidan", "N5", "关闭"),
        ("教える", "おしえる", "ichidan", "N5", "教"),
        ("借りる", "かりる", "ichidan", "N5", "借入"),
        ("着る", "きる", "ichidan", "N5", "穿"),
        ("出る", "でる", "ichidan", "N5", "出去"),
        ("忘れる", "わすれる", "ichidan", "N5", "忘记"),
        ("覚える", "おぼえる", "ichidan", "N5", "记住"),
        ("浴びる", "あびる", "ichidan", "N5", "淋浴"),
        ("降りる", "おりる", "ichidan", "N5", "下车/下来"),
        ("答える", "こたえる", "ichidan", "N5", "回答"),
        ("並べる", "ならべる", "ichidan", "N5", "排列"),
        # --- Kuru & Suru ---
        ("来る", "くる", "kuru", "N5", "来（カ变）"),
        ("する", "する", "suru", "N5", "做（サ变）"),
        ("勉強する", "べんきょうする", "suru_compound", "N5", "学习"),
        ("散歩する", "さんぽする", "suru_compound", "N5", "散步"),
        ("練習する", "れんしゅうする", "suru_compound", "N5", "练习"),
        ("旅行する", "りょこうする", "suru_compound", "N5", "旅行"),
        ("料理する", "りょうりする", "suru_compound", "N5", "做饭"),
        ("結婚する", "けっこんする", "suru_compound", "N5", "结婚"),
        # --- N5/N4 Adjectives ---
        ("高い", "たかい", "i_adj", "N5", "高/贵"),
        ("安い", "やすい", "i_adj", "N5", "便宜"),
        ("大きい", "おおきい", "i_adj", "N5", "大"),
        ("小さい", "ちいさい", "i_adj", "N5", "小"),
        ("新しい", "あたらしい", "i_adj", "N5", "新"),
        ("古い", "ふるい", "i_adj", "N5", "旧"),
        ("暑い", "あつい", "i_adj", "N5", "热（天气）"),
        ("寒い", "さむい", "i_adj", "N5", "冷（天气）"),
        ("忙しい", "いそがしい", "i_adj", "N5", "忙碌"),
        ("楽しい", "たのしい", "i_adj", "N5", "愉快"),
        ("難しい", "むずかしい", "i_adj", "N5", "困难"),
        ("易しい", "やさしい", "i_adj", "N5", "容易"),
        ("いい", "いい", "i_adj_ii", "N5", "好（よい原型变化）"),
        ("美しい", "うつくしい", "i_adj", "N4", "美丽"),
        ("危ない", "あぶない", "i_adj", "N4", "危险"),
        ("詳しい", "くわしい", "i_adj", "N3", "详细/熟悉"),
        ("厳しい", "きびしい", "i_adj", "N3", "严格"),
        ("寂しい", "さびしい", "i_adj", "N4", "寂寞"),
        ("静か", "しずか", "na_adj", "N5", "安静"),
        ("有名", "ゆうめい", "na_adj", "N5", "有名"),
        ("元気", "げんき", "na_adj", "N5", "精神"),
        ("便利", "べんり", "na_adj", "N5", "方便"),
        ("簡単", "かんたん", "na_adj", "N5", "简单"),
        ("好き", "すき", "na_adj", "N5", "喜欢"),
        ("きれい", "きれい", "na_adj", "N5", "漂亮/干净（假い形）"),
        ("丁寧", "ていねい", "na_adj", "N4", "礼貌/细致"),
        ("特別", "とくべつ", "na_adj", "N4", "特别"),
        ("必要", "ひつよう", "na_adj", "N4", "必要"),
        # --- N4 Verbs ---
        ("笑う", "わらう", "godan", "N4", "笑"),
        ("払う", "はらう", "godan", "N4", "支付"),
        ("習う", "ならう", "godan", "N4", "学习（向人）"),
        ("手伝う", "てつだう", "godan", "N4", "帮忙"),
        ("選ぶ", "えらぶ", "godan", "N4", "选择"),
        ("運ぶ", "はこぶ", "godan", "N4", "搬运"),
        ("噛む", "かむ", "godan", "N4", "咬"),
        ("盗む", "ぬすむ", "godan", "N4", "偷"),
        ("進む", "すすむ", "godan", "N4", "前进"),
        ("届く", "とどく", "godan", "N4", "送到"),
        ("動く", "うごく", "godan", "N4", "移动"),
        ("焼く", "やく", "godan", "N4", "烤/烧"),
        ("驚く", "おどろく", "godan", "N4", "惊讶"),
        ("注ぐ", "そそぐ", "godan", "N4", "倒入"),
        ("騒ぐ", "さわぐ", "godan", "N4", "喧闹"),
        ("残る", "のこる", "godan", "N4", "残留"),
        ("踊る", "おどる", "godan", "N4", "跳舞"),
        ("祈る", "いのる", "godan", "N4", "祈祷"),
        ("滑る", "すべる", "godan", "N4", "滑（假一段）"),
        ("しゃべる", "しゃべる", "godan", "N4", "聊天（假一段）"),
        ("探す", "さがす", "godan", "N4", "寻找"),
        ("落とす", "おとす", "godan", "N4", "弄掉"),
        ("直す", "なおす", "godan", "N4", "修理/改正"),
        ("集める", "あつめる", "ichidan", "N4", "收集"),
        ("決める", "きめる", "ichidan", "N4", "决定"),
        ("調べる", "しらべる", "ichidan", "N4", "调查"),
        ("続ける", "つづける", "ichidan", "N4", "继续"),
        ("届ける", "とどける", "ichidan", "N4", "送到（他）"),
        ("育てる", "そだてる", "ichidan", "N4", "养育"),
        ("変える", "かえる", "ichidan", "N4", "改变"),
        ("伝える", "つたえる", "ichidan", "N4", "传达"),
        ("準備する", "じゅんびする", "suru_compound", "N4", "准备"),
        ("説明する", "せつめいする", "suru_compound", "N4", "说明"),
        ("案内する", "あんないする", "suru_compound", "N4", "向导/带路"),
        ("相談する", "そうだんする", "suru_compound", "N4", "商量"),
        ("失敗する", "しっぱいする", "suru_compound", "N4", "失败"),
        ("成功する", "せいこうする", "suru_compound", "N4", "成功"),
        # --- N3 Verbs ---
        ("守る", "まもる", "godan", "N3", "守护"),
        ("破る", "やぶる", "godan", "N3", "撕破/打破"),
        ("許す", "ゆるす", "godan", "N3", "原谅"),
        ("目指す", "めざす", "godan", "N3", "以…为目标"),
        ("示す", "しめす", "godan", "N3", "表示/展示"),
        ("満たす", "みたす", "godan", "N3", "满足"),
        ("築く", "きずく", "godan", "N3", "构筑"),
        ("防ぐ", "ふせぐ", "godan", "N3", "防止"),
        ("望む", "のぞむ", "godan", "N3", "期望"),
        ("学ぶ", "まなぶ", "godan", "N3", "学习"),
        ("結ぶ", "むすぶ", "godan", "N3", "系/缔结"),
        ("戦う", "たたかう", "godan", "N3", "战斗"),
        ("失う", "うしなう", "godan", "N3", "失去"),
        ("疑う", "うたがう", "godan", "N3", "怀疑"),
        ("焦る", "あせる", "godan", "N3", "焦躁（假一段）"),
        ("限る", "かぎる", "godan", "N3", "限制（假一段）"),
        ("認める", "みとめる", "ichidan", "N3", "承认/认可"),
        ("進める", "すすめる", "ichidan", "N3", "推进"),
        ("求める", "もとめる", "ichidan", "N3", "追求/要求"),
        ("信じる", "しんじる", "ichidan", "N3", "相信"),
        ("感じる", "かんじる", "ichidan", "N3", "感觉"),
        ("比べる", "くらべる", "ichidan", "N3", "比较"),
        ("抑える", "おさえる", "ichidan", "N3", "抑制"),
        ("確認する", "かくにんする", "suru_compound", "N3", "确认"),
        ("解決する", "かいけつする", "suru_compound", "N3", "解决"),
        ("参加する", "さんかする", "suru_compound", "N3", "参加"),
        ("表現する", "ひょうげんする", "suru_compound", "N3", "表达"),
        # --- N2 Verbs ---
        ("損なう", "そこなう", "godan", "N2", "损害"),
        ("伴う", "ともなう", "godan", "N2", "伴随"),
        ("補う", "おぎなう", "godan", "N2", "弥补"),
        ("担う", "になう", "godan", "N2", "承担"),
        ("妨げる", "さまたげる", "ichidan", "N2", "妨碍"),
        ("促す", "うながす", "godan", "N2", "敦促"),
        ("及ぼす", "およぼす", "godan", "N2", "波及/产生影响"),
        ("貫く", "つらぬく", "godan", "N2", "贯彻"),
        ("描く", "えがく", "godan", "N2", "描绘"),
        ("踏む", "ふむ", "godan", "N2", "踩/履行"),
        ("臨む", "のぞむ", "godan", "N2", "面对/出席"),
        ("誇張する", "こちょうする", "suru_compound", "N2", "夸张"),
        ("検討する", "けんとうする", "suru_compound", "N2", "探讨"),
        ("維持する", "いじする", "suru_compound", "N2", "维持"),
        ("導入する", "どうにゅうする", "suru_compound", "N2", "导入/引进"),
        ("継続する", "けいぞくする", "suru_compound", "N2", "持续"),
        ("把握する", "はあくする", "suru_compound", "N2", "把握"),
        # --- N1 Verbs (incl. classical zaru_wo_enai focus) ---
        ("免れる", "まぬがれる", "ichidan", "N1", "免除/避免"),
        ("講じる", "こうじる", "ichidan", "N1", "采取（对策）"),
        ("禁じる", "きんじる", "ichidan", "N1", "禁止"),
        ("省みる", "かえりみる", "ichidan", "N1", "反省"),
        ("委ねる", "ゆだねる", "ichidan", "N1", "委托"),
        ("掲げる", "かかげる", "ichidan", "N1", "高举/提出"),
        ("覆す", "くつがえす", "godan", "N1", "推翻"),
        ("費やす", "ついやす", "godan", "N1", "耗费"),
        ("培う", "つちかう", "godan", "N1", "培养"),
        ("阻む", "はばむ", "godan", "N1", "阻碍"),
        ("購う", "あがなう", "godan", "N1", "购买/赎回"),
        ("怠る", "おこたる", "godan", "N1", "疏忽/怠慢"),
        ("顧みる", "かえりみる", "ichidan", "N1", "回顾"),
        ("断念する", "だんねんする", "suru_compound", "N1", "放弃"),
        ("撤回する", "てっかいする", "suru_compound", "N1", "撤回"),
        ("遂行する", "すいこうする", "suru_compound", "N1", "执行"),
        ("譲歩する", "じょうほする", "suru_compound", "N1", "让步"),
        ("容認する", "ようにんする", "suru_compound", "N1", "容许/承认"),
        ("払拭する", "ふっしょくする", "suru_compound", "N1", "扫除/消除"),
        ("顕著", "けんちょ", "na_adj", "N1", "显著"),
        ("不可欠", "ふかけつ", "na_adj", "N1", "不可或缺"),
        ("厳格", "げんかく", "na_adj", "N1", "严格"),
    ]
    out = []
    for idx, (surf, read, grp, lv, mean) in enumerate(rows):
        out.append({
            "id": f"vb-{idx+1:03d}",
            "surface": surf,
            "reading": read,
            "group": grp,
            "level": lv,
            "meaning": mean,
        })
    write_json("verbs_core.json", out)


def build_sentences():
    with open(OLD_SENTENCES, encoding="utf-8") as f:
        base = json.load(f)

    extra = [
        {
            "id": "surg-n3-ex1", "level": "N3", "ruleTag": "syntax_n3_relative_clause",
            "title": "电车遗失物招领",
            "hint": "斩切定语与地点状语，锁定物品的去向。",
            "segments": [
                {"id": "s1", "text": "今朝の通勤電車に置き忘れてしまった", "reading": "けさのつうきんでんしゃにおきわすれてしまった", "role": "modifier", "label": "长定语从句"},
                {"id": "s2", "text": "青い傘は、", "reading": "あおいかさは、", "role": "core", "label": "主语"},
                {"id": "s3", "text": "先ほど駅員さんの連絡により", "reading": "さきほどえきいんさんのれんらくにより", "role": "modifier", "label": "原因/渠道状语"},
                {"id": "s4", "text": "無事に見つかりました。", "reading": "ぶじにみつかりました。", "role": "core", "label": "核心谓语"},
            ],
            "coreSummary": "青い傘は 無事に見つかりました。",
            "translation": "今天早上忘在通勤电车上的那把蓝伞，刚刚接到站务员联系，已经平安找到了。",
            "question": "这句话的核心结果是什么？",
            "options": [
                {"text": "那把蓝伞平安找到了", "correct": True, "feedback": "精准！主干就是「青い傘は無事に見つかりました」。"},
                {"text": "蓝伞彻底弄丢了", "correct": False, "feedback": "「見つかりました」表示已经找到。"},
                {"text": "站务员忘带雨伞了", "correct": False, "feedback": "是说话人忘在电车上的，站务员只是联系告知。"},
            ],
        },
        {
            "id": "surg-n3-ex2", "level": "N3", "ruleTag": "syntax_n3_relative_clause",
            "title": "京都茶屋营业告示",
            "hint": "切掉修饰「抹茶ケーキ」与时间条件的词块。",
            "segments": [
                {"id": "s1", "text": "宇治の茶葉を贅沢に使って焼き上げた", "reading": "うじのちゃばをぜいたくにつかってやきあげた", "role": "modifier", "label": "定语从句"},
                {"id": "s2", "text": "季節限定の抹茶ケーキは、", "reading": "きせつげんていのまっちゃけーきは、", "role": "core", "label": "主语"},
                {"id": "s3", "text": "週末の午後に限り", "reading": "しゅうまつのおごにかぎり", "role": "modifier", "label": "条件限定"},
                {"id": "s4", "text": "店内でお召し上がりいただけます。", "reading": "てんないでおめしあがりいただけます。", "role": "core", "label": "核心谓语（敬语）"},
            ],
            "coreSummary": "抹茶ケーキは 店内でお召し上がりいただけます。",
            "translation": "奢华选用宇治茶叶烘焙的季节限定抹茶蛋糕，仅限周末下午可在店内享用。",
            "question": "斩去修饰后，核心告知是什么？",
            "options": [
                {"text": "抹茶蛋糕可以在店内享用", "correct": True, "feedback": "准确！「お召し上がりいただけます」是「食べられます」的敬语。"},
                {"text": "茶屋周末全天停业", "correct": False, "feedback": "「週末の午後に限り」恰恰说明周末下午提供。"},
                {"text": "抹茶蛋糕只允许外带", "correct": False, "feedback": "原文写的是「店内で（在店内）」。"},
            ],
        },
        {
            "id": "surg-n3-ex3", "level": "N3", "ruleTag": "syntax_n3_relative_clause",
            "title": "社团合宿日程通知",
            "hint": "斩切地点变更说明的修饰语，抓住集合时间。",
            "segments": [
                {"id": "s1", "text": "当初体育館のロビーで予定していた", "reading": "とうしょたいいくかんのろびーでよていしていた", "role": "modifier", "label": "过去定语"},
                {"id": "s2", "text": "明日の集合場所は、", "reading": "あすのしゅうごうばしょは、", "role": "core", "label": "主语"},
                {"id": "s3", "text": "施設点検が長引いているため", "reading": "しせつてんけんがながびいているため", "role": "modifier", "label": "原因状语"},
                {"id": "s4", "text": "正門前の広場に変更されます。", "reading": "せいもんまえのひろばにへんこうされます。", "role": "core", "label": "核心谓语"},
            ],
            "coreSummary": "明日の集合場所は 正門前の広場に変更されます。",
            "translation": "原定于体育馆大厅的明天集合地点，因设施检修延长而变更为正门前广场。",
            "question": "明天最终的集合安排是？",
            "options": [
                {"text": "改为在正门前广场集合", "correct": True, "feedback": "精准！主干是「集合場所は正門前の広場に変更されます」。"},
                {"text": "仍在体育馆大厅集合", "correct": False, "feedback": "体育馆大厅是「当初予定していた」的原地点。"},
                {"text": "明天的活动取消", "correct": False, "feedback": "只变更了集合地点，未取消活动。"},
            ],
        },
        {
            "id": "surg-n2-ex1", "level": "N2", "ruleTag": "syntax_n2_newspaper_clause",
            "title": "环保包装推行社论",
            "hint": "斩切背景状语与递进修饰，锁定零售行业的趋势。",
            "segments": [
                {"id": "s1", "text": "プラスチックごみの削減が国際的な課題となるなか、", "reading": "ぷらすちっくごみのさくげんがこくさいてきなかだいとなるなか、", "role": "modifier", "label": "背景状语（なか）"},
                {"id": "s2", "text": "国内の主要小売チェーンは", "reading": "こくないのしゅようこうりちぇーんは", "role": "core", "label": "主语"},
                {"id": "s3", "text": "コスト増を覚悟のうえで", "reading": "こすとぞうをかくごのうえで", "role": "modifier", "label": "条件状语（うえで）"},
                {"id": "s4", "text": "紙製容器への切り替えを加速している。", "reading": "かみせいようきへのきりかえをかそくしている。", "role": "core", "label": "核心谓语"},
            ],
            "coreSummary": "主要小売チェーンは 紙製容器への切り替えを加速している。",
            "translation": "在削减塑料垃圾成为国际课题的背景下，国内主要零售连锁企业不惜承担成本上升，正加速转向纸质容器。",
            "question": "零售企业正在推进的核心行动是？",
            "options": [
                {"text": "加速改用纸质容器", "correct": True, "feedback": "精准捕捉「紙製容器への切り替えを加速している」！"},
                {"text": "放弃环保以削减成本", "correct": False, "feedback": "原文是「コスト増を覚悟のうえで（明知成本上升仍）」。"},
                {"text": "增加塑料袋的使用", "correct": False, "feedback": "与主旨完全相反。"},
            ],
        },
        {
            "id": "surg-n2-ex2", "level": "N2", "ruleTag": "syntax_n2_newspaper_clause",
            "title": "城市绿化的长期价值",
            "hint": "切掉举例与修饰，看清「にとどまらない」之后的判断。",
            "segments": [
                {"id": "s1", "text": "都心部に設けられた大規模な屋上庭園は、", "reading": "としんぶにもうけられただいきぼなおくじょうていえんは、", "role": "core", "label": "主语"},
                {"id": "s2", "text": "単なる市民の憩いの場という枠にとどまらず、", "reading": "たんなるしみんのいこいのばというわくにとどまらず、", "role": "modifier", "label": "递进铺垫"},
                {"id": "s3", "text": "夏のヒートアイランド現象を緩和するうえで", "reading": "なつのひーとあいらんどげんしょうをかんわするうえで", "role": "modifier", "label": "作用限定"},
                {"id": "s4", "text": "大きな役割を担っている。", "reading": "おおきなやくわりをになっている。", "role": "core", "label": "核心谓语"},
            ],
            "coreSummary": "屋上庭園は 大きな役割を担っている。",
            "translation": "设于市中心的大型屋顶花园不仅局限于市民休憩场所，在缓解夏季热岛效应方面也承担着重要作用。",
            "question": "屋顶花园被强调的核心价值是？",
            "options": [
                {"text": "承担着重要的环境调节作用", "correct": True, "feedback": "「役割を担っている」正是核心谓语！"},
                {"text": "仅仅是一个散步休息的场所", "correct": False, "feedback": "「単なる〜にとどまらず」否定了“仅仅如此”。"},
                {"text": "加剧了夏季市中心的高温", "correct": False, "feedback": "「緩和する」是缓解，不是加剧。"},
            ],
        },
        {
            "id": "surg-n2-ex3", "level": "N2", "ruleTag": "syntax_n2_newspaper_clause",
            "title": "传统文化与现代设计",
            "hint": "斩切让步和修饰，直达设计师的新理念。",
            "segments": [
                {"id": "s1", "text": "伝統工芸の技法を守ることの難しさにもかかわらず、", "reading": "でんとうこうげいのぎほうをまもることのむずかしさにもかかわらず、", "role": "modifier", "label": "让步状语"},
                {"id": "s2", "text": "若い世代の職人たちは", "reading": "わかいせだいのしょくにんたちは", "role": "core", "label": "主语"},
                {"id": "s3", "text": "現代の暮らしに馴染む形へと", "reading": "げんだいのくらしになじむかたちへと", "role": "modifier", "label": "方向修饰"},
                {"id": "s4", "text": "新たな価値を再構築しつつある。", "reading": "あらたなかちをさいこうちくしつつある。", "role": "core", "label": "核心谓语"},
            ],
            "coreSummary": "若い職人たちは 新たな価値を再構築しつつある。",
            "translation": "尽管守护传统工艺技法颇为艰难，年轻一代匠人正朝着融入现代生活的形态重构其新价值。",
            "question": "年轻一代匠人正在做什么？",
            "options": [
                {"text": "正在重构传统工艺的新价值", "correct": True, "feedback": "抓得准！「〜つつある」表示正在持续推进。"},
                {"text": "已经放弃传承传统技法", "correct": False, "feedback": "与「再構築しつつある」相反。"},
                {"text": "拒绝一切现代生活元素", "correct": False, "feedback": "原文写的是「現代の暮らしに馴染む形へと」。"},
            ],
        },
        {
            "id": "surg-n2-ex4", "level": "N2", "ruleTag": "syntax_n2_newspaper_clause",
            "title": "读书习惯的调查报告",
            "hint": "斩切条件修饰，锁定电子书与纸质书的共存结论。",
            "segments": [
                {"id": "s1", "text": "スマートフォンでの読書が広く定着した現在でも、", "reading": "すまーとふぉんでのどくしょがひろくていちゃくしたげんざいでも、", "role": "modifier", "label": "让步时间状语"},
                {"id": "s2", "text": "紙の書籍を手に取る読者は", "reading": "かみのしょせきをてにとるどくしゃは", "role": "core", "label": "主语"},
                {"id": "s3", "text": "愛着や集中しやすさを理由に", "reading": "あいちゃくやしゅうちゅうしやすさをりゆうに", "role": "modifier", "label": "原因修饰"},
                {"id": "s4", "text": "一定数を維持し続けている。", "reading": "いっていすうをいじしつづけている。", "role": "core", "label": "核心谓语"},
            ],
            "coreSummary": "紙の書籍の読者は 一定数を維持し続けている。",
            "translation": "即便在手机阅读广泛普及的今天，出于喜爱与易于专注等理由，手捧纸质书的读者依然保持着一定数量。",
            "question": "调查报告得出的核心现状是？",
            "options": [
                {"text": "纸质书读者依然维持着一定规模", "correct": True, "feedback": "准确！「一定数を維持し続けている」。"},
                {"text": "纸质书读者已经彻底归零", "correct": False, "feedback": "与原文相反。"},
                {"text": "手机阅读尚未普及", "correct": False, "feedback": "原文明确说「広く定着した」。"},
            ],
        },
        {
            "id": "surg-n1-ex1", "level": "N1", "ruleTag": "syntax_n1_nested_clauses",
            "title": "哲学散文：语言与思考边界",
            "hint": "剥离嵌套比喻与条件修饰，锁定「〜ずにはいられない」的必然判断。",
            "segments": [
                {"id": "s1", "text": "思考という営みそのものが言葉の網目に支えられている以上、", "reading": "しこうといういとなみそのものがことばのあみめにささえられているいじょう、", "role": "modifier", "label": "前提状语（以上）"},
                {"id": "s2", "text": "我々は", "reading": "われわれは", "role": "core", "label": "主语"},
                {"id": "s3", "text": "表現の精密さを磨き上げる努力を", "reading": "ひょうげんのせいみつさをみがきあげるどりょくを", "role": "modifier", "label": "长宾语修饰"},
                {"id": "s4", "text": "怠らずに歩み続けざるを得ないのである。", "reading": "おこたらずにあゆみつづけざるをえないのである。", "role": "core", "label": "核心谓语（ざるを得ない）"},
            ],
            "coreSummary": "我々は 努力を怠らず歩み続けざるを得ない。",
            "translation": "既然思考这一行为本身依托于语言的网格，我们便不得不毫不懈怠地持续打磨表达的精密性。",
            "question": "作者用「〜ざるを得ない」表达了什么？",
            "options": [
                {"text": "我们不得不持续打磨表达的精密性", "correct": True, "feedback": "漂亮！「〜ざるを得ない」即“不得不”，常接古语未然形。"},
                {"text": "我们可以完全抛弃语言去思考", "correct": False, "feedback": "与前提「言葉の網目に支えられている以上」矛盾。"},
                {"text": "表达越模糊越有利于思考", "correct": False, "feedback": "原文强调「精密さを磨き上げる」。"},
            ],
        },
        {
            "id": "surg-n1-ex2", "level": "N1", "ruleTag": "syntax_n1_nested_clauses",
            "title": "社会学论考：制度与信任成本",
            "hint": "切掉中间两层定语与附带说明，抓住最终论点。",
            "segments": [
                {"id": "s1", "text": "透明性の高い合意形成の仕組みを欠いた組織は、", "reading": "とうめいせいのたかいごういけいせいのしくみをかいたそしきは、", "role": "core", "label": "主语"},
                {"id": "s2", "text": "たとえ短期的な成果を挙げたとしても、", "reading": "たとえたんきてきなせいかをあげたとしても、", "role": "modifier", "label": "让步假设（たとえ〜ても）"},
                {"id": "s3", "text": "構成員相互の信頼が次第に損なわれ、", "reading": "こうせいいんそうごのしんらいがしだいにそこなわれ、", "role": "modifier", "label": "中间过程"},
                {"id": "s4", "text": "長期的な存続は危ぶまれる。", "reading": "ちょうきてきなそんぞくはあやぶまれる。", "role": "core", "label": "核心论断"},
            ],
            "coreSummary": "仕組みを欠いた組織は 長期的な存続が危ぶまれる。",
            "translation": "缺乏高透明共识形成机制的组织，即便能取得短期成果，成员间的信任也会逐渐受损，其长期存续岌岌可危。",
            "question": "核心论断在警告什么？",
            "options": [
                {"text": "缺乏透明机制的组织难以长期存续", "correct": True, "feedback": "精准！剥离让步与过程后直达「存続は危ぶまれる」。"},
                {"text": "只要短期成绩好就不需要共识机制", "correct": False, "feedback": "「たとえ〜としても」恰恰否定了短期成果的豁免权。"},
                {"text": "透明机制会破坏成员间信任", "correct": False, "feedback": "逻辑正好写反了。"},
            ],
        },
        {
            "id": "surg-n1-ex3", "level": "N1", "ruleTag": "syntax_n1_nested_clauses",
            "title": "古典美学：留白与想象力",
            "hint": "斩切插入的对比句，提炼「余白こそが」后的主旨。",
            "segments": [
                {"id": "s1", "text": "すべてを言葉や線で埋め尽くすのではなく、", "reading": "すべてをことばやせんでうめつくすのではなく、", "role": "modifier", "label": "对比否定"},
                {"id": "s2", "text": "あえて残された静かな余白こそが、", "reading": "あえてのこされたしずかなよはくこそが、", "role": "core", "label": "强调主语（こそが）"},
                {"id": "s3", "text": "鑑賞者それぞれの記憶と響き合うことで、", "reading": "かんしょうしゃそれぞれのきおくとひびきあうことで、", "role": "modifier", "label": "方式状语"},
                {"id": "s4", "text": "作品に底知れぬ奥行きをもたらす。", "reading": "さくひんにそこしれぬおくゆきをもたらす。", "role": "core", "label": "核心谓语"},
            ],
            "coreSummary": "静かな余白こそが 作品に奥行きをもたらす。",
            "translation": "并非用文字与线条填满一切，恰恰是刻意留下的静谧留白，通过与每位观者的记忆共鸣，为作品带来深邃的层次。",
            "question": "这段美学评述的核心观点是？",
            "options": [
                {"text": "刻意留下的留白赋予作品深邃的层次感", "correct": True, "feedback": "一针见血！「こそが」锁定「静かな余白」。"},
                {"text": "好作品必须填满每一寸画面", "correct": False, "feedback": "与「埋め尽くすのではなく」相反。"},
                {"text": "留白会导致观者无法产生共鸣", "correct": False, "feedback": "原文写的是「記憶と響き合う」。"},
            ],
        },
        {
            "id": "surg-n1-ex4", "level": "N1", "ruleTag": "syntax_n1_nested_clauses",
            "title": "科学史随笔：偶然与必然",
            "hint": "斩切状语与定语，把握「〜なくして〜ない」双重否定。",
            "segments": [
                {"id": "s1", "text": "歴史を塗り替えてきた画期的な発見も、", "reading": "れきしをぬりかえてきたかっきてきなはっけんも、", "role": "core", "label": "主语"},
                {"id": "s2", "text": "単なる幸運の産物に見えるかもしれないが、", "reading": "たんなるこううんのさんぶつにみえるかもしれないが、", "role": "modifier", "label": "让步推测"},
                {"id": "s3", "text": "長年にわたる地道な検証の積み重ねなくしては、", "reading": "ながねんにわたるじみちなけんしょうのつみかさねなくしては、", "role": "modifier", "label": "必要条件（なくしては）"},
                {"id": "s4", "text": "決して結実することはなかったのである。", "reading": "けっしてけつじつすることはなかったのである。", "role": "core", "label": "核心谓语"},
            ],
            "coreSummary": "画期的な発見も 地道な検証なくしては結実しなかった。",
            "translation": "改写历史的划时代发现或许乍看只是好运的产物，但若没有长年脚踏实地的验证积累，绝不可能结出硕果。",
            "question": "划时代发现得以实现的关键前提是？",
            "options": [
                {"text": "长年脚踏实地的验证积累", "correct": True, "feedback": "精准识破了「〜なくしては〜ない」的必要条件结构！"},
                {"text": "完全依赖偶然的运气", "correct": False, "feedback": "只是「見えるかもしれないが」的表象。"},
                {"text": "无需验证即可立即成功", "correct": False, "feedback": "与句意完全相反。"},
            ],
        },
        {
            "id": "surg-n1-ex5", "level": "N1", "ruleTag": "syntax_n1_nested_clauses",
            "title": "外交公文：协议与妥协",
            "hint": "切掉修饰从句与让步铺垫，直取核心承诺。",
            "segments": [
                {"id": "s1", "text": "双方の主張が鋭く対立する争点を抱えつつも、", "reading": "そうほうのしゅちょうがするどくたいりつするそうてんをかかえつつも、", "role": "modifier", "label": "让步状语（つつも）"},
                {"id": "s2", "text": "当事国代表団は", "reading": "とうじこくだいひょうだんは", "role": "core", "label": "主语"},
                {"id": "s3", "text": "地域全体の安定を損なわないための現実的妥協として、", "reading": "ちいきぜんたいのあんていをそこなわないためのげんじつてきだきょうとして、", "role": "modifier", "label": "目的/定位"},
                {"id": "s4", "text": "段階的な協議の継続に合意した。", "reading": "だんかいてきなきょうぎのけいぞくにごういした。", "role": "core", "label": "核心谓语"},
            ],
            "coreSummary": "代表団は 協議の継続に合意した。",
            "translation": "尽管双方在争点上主张尖锐对立，作为避免损害地区整体稳定的务实妥协，当事国代表团仍就分阶段持续磋商达成了共识。",
            "question": "代表团最终达成的共识是什么？",
            "options": [
                {"text": "同意分阶段继续开展磋商", "correct": True, "feedback": "一刀精准！核心谓语为「段階的な協議の継続に合意した」。"},
                {"text": "宣布彻底中断所有谈判", "correct": False, "feedback": "与「継続に合意した」相反。"},
                {"text": "双方已毫无分歧地解决全部争点", "correct": False, "feedback": "原文开头仍明确说「争点を抱えつつも」。"},
            ],
        },
    ]

    existing_ids = {s.get("id") for s in base}
    for ex in extra:
        if ex["id"] not in existing_ids:
            base.append(ex)

    write_json("sentences.json", base)


def build_chapters():
    chapters = [
        {
            "id": "ch0", "index": 0, "code": "00", "level": "PRE",
            "title": "五十音启程岛", "jp_title": "かなの島",
            "subtitle": "零基础启蒙 · 清浊拗音与东京高低音调",
            "theme_color": "#79C2E6", "accent_color": "#F391B1",
            "overworld_id": "starter_island",
            "unlock_req": "",
            "stages": [
                {"id": "st-0-1", "kind": "kana", "mode": "kana_build", "title": "あ行与か行初音", "level": "PRE", "target_count": 5, "npc": "miko", "pos": [5, 7]},
                {"id": "st-0-2", "kind": "kana", "mode": "kana_build", "title": "さ〜な行拼合", "level": "PRE", "target_count": 5, "npc": "miko", "pos": [9, 6]},
                {"id": "st-0-3", "kind": "kana", "mode": "dakuten", "title": "浊点与半浊点锻印", "level": "PRE", "target_count": 5, "npc": "smith", "pos": [12, 9]},
                {"id": "st-0-4", "kind": "kana", "mode": "yoon", "title": "小拗音共振工坊", "level": "PRE", "target_count": 5, "npc": "smith", "pos": [8, 11]},
                {"id": "st-0-5", "kind": "kana", "mode": "pitch", "title": "雨与糖 · 音调听辨", "level": "PRE", "target_count": 5, "npc": "scholar", "pos": [14, 5]},
                {"id": "st-0-6", "kind": "kana", "mode": "pitch", "title": "启程岛晋级试炼", "level": "PRE", "target_count": 6, "npc": "miko", "pos": [11, 3], "is_boss": True},
            ],
        },
        {
            "id": "ch1", "index": 1, "code": "01", "level": "N5",
            "title": "N5 朝露镇", "jp_title": "朝露の町",
            "subtitle": "日常基石 · 五段/一段音便与基础句型",
            "theme_color": "#7EBE6B", "accent_color": "#FFD56B",
            "overworld_id": "asatsuyu_town",
            "unlock_req": "st-0-6",
            "stages": [
                {"id": "st-1-1", "kind": "kana", "mode": "pitch", "title": "三拍词音调巡礼", "level": "N5", "target_count": 5, "npc": "tea_lady", "pos": [4, 8]},
                {"id": "st-1-2", "kind": "morph", "forms": ["masu", "nai"], "title": "铁匠炉 · ます/ない", "level": "N5", "target_count": 5, "npc": "smith", "pos": [11, 7]},
                {"id": "st-1-3", "kind": "morph", "forms": ["te", "ta"], "title": "音便大考验 · て/た", "level": "N5", "target_count": 6, "npc": "smith", "pos": [13, 10]},
                {"id": "st-1-4", "kind": "syntax", "mode": "grammar", "title": "茶屋点单接续", "level": "N5", "target_count": 5, "npc": "tea_lady", "pos": [7, 5]},
                {"id": "st-1-5", "kind": "morph", "forms": ["te", "nai", "ta", "adverb"], "title": "形容词变形练兵", "level": "N5", "target_count": 5, "npc": "scholar", "pos": [15, 6]},
                {"id": "st-1-6", "kind": "syntax", "mode": "grammar", "title": "朝露镇晋级试炼", "level": "N5", "target_count": 6, "npc": "scholar", "pos": [9, 3], "is_boss": True},
            ],
        },
        {
            "id": "ch2", "index": 2, "code": "02", "level": "N4",
            "title": "N4 樱风学园", "jp_title": "桜風学園",
            "subtitle": "表达跃迁 · 可能/意向/条件与假一段陷阱",
            "theme_color": "#F391B1", "accent_color": "#79C2E6",
            "overworld_id": "asatsuyu_town",
            "unlock_req": "st-1-6",
            "stages": [
                {"id": "st-2-1", "kind": "morph", "forms": ["potential", "volitional"], "title": "可能与意向之锻", "level": "N4", "target_count": 5},
                {"id": "st-2-2", "kind": "morph", "forms": ["ba", "imperative"], "title": "假定ば与命令形", "level": "N4", "target_count": 5},
                {"id": "st-2-3", "kind": "syntax", "mode": "grammar", "title": "校园社团对话接续", "level": "N4", "target_count": 5},
                {"id": "st-2-4", "kind": "kana", "mode": "pitch", "title": "高阶最小对立对", "level": "N4", "target_count": 5},
                {"id": "st-2-5", "kind": "syntax", "mode": "grammar", "title": "授受与てある辨析", "level": "N4", "target_count": 5},
                {"id": "st-2-6", "kind": "morph", "forms": ["potential", "ba", "te", "ta"], "title": "樱风学园晋级试炼", "level": "N4", "target_count": 6, "is_boss": True},
            ],
        },
        {
            "id": "ch3", "index": 3, "code": "03", "level": "N3",
            "title": "N3 银座电车", "jp_title": "銀座電鉄",
            "subtitle": "实战桥梁 · 被动/使役与初阶长难句斩切",
            "theme_color": "#5DA8CF", "accent_color": "#F4A938",
            "overworld_id": "asatsuyu_town",
            "unlock_req": "st-2-6",
            "stages": [
                {"id": "st-3-1", "kind": "morph", "forms": ["passive", "causative"], "title": "被动与使役工坊", "level": "N3", "target_count": 5},
                {"id": "st-3-2", "kind": "morph", "forms": ["causative_passive"], "title": "使役被动终极铸造", "level": "N3", "target_count": 5},
                {"id": "st-3-3", "kind": "syntax", "mode": "grammar", "title": "站台广播接续拼装", "level": "N3", "target_count": 5},
                {"id": "st-3-4", "kind": "syntax", "mode": "surgery", "title": "商务邮件主干剥离", "level": "N3", "target_count": 3},
                {"id": "st-3-5", "kind": "syntax", "mode": "surgery", "title": "定语丛林斩切", "level": "N3", "target_count": 3},
                {"id": "st-3-6", "kind": "syntax", "mode": "surgery", "title": "银座电车晋级试炼", "level": "N3", "target_count": 4, "is_boss": True},
            ],
        },
        {
            "id": "ch4", "index": 4, "code": "04", "level": "N2",
            "title": "N2 墨林书社", "jp_title": "墨林書社",
            "subtitle": "阅读飞跃 · 社论接续与多重修饰剖析",
            "theme_color": "#6E8E78", "accent_color": "#E6B86A",
            "overworld_id": "asatsuyu_town",
            "unlock_req": "st-3-6",
            "stages": [
                {"id": "st-4-1", "kind": "syntax", "mode": "grammar", "title": "书面逻辑接续Ⅰ", "level": "N2", "target_count": 5},
                {"id": "st-4-2", "kind": "syntax", "mode": "grammar", "title": "书面逻辑接续Ⅱ", "level": "N2", "target_count": 5},
                {"id": "st-4-3", "kind": "morph", "forms": ["passive", "causative_passive", "ba"], "title": "高阶复合动词锻造", "level": "N2", "target_count": 5},
                {"id": "st-4-4", "kind": "syntax", "mode": "surgery", "title": "新闻社论解剖", "level": "N2", "target_count": 3},
                {"id": "st-4-5", "kind": "syntax", "mode": "surgery", "title": "让步与部分否定", "level": "N2", "target_count": 3},
                {"id": "st-4-6", "kind": "syntax", "mode": "surgery", "title": "墨林书社晋级试炼", "level": "N2", "target_count": 4, "is_boss": True},
            ],
        },
        {
            "id": "ch5", "index": 5, "code": "05", "level": "N1",
            "title": "N1 紫宸京都", "jp_title": "紫宸京都",
            "subtitle": "登峰造极 · 文语残留、古籍文献与哲学长句",
            "theme_color": "#8E72A8", "accent_color": "#FFD56B",
            "overworld_id": "asatsuyu_town",
            "unlock_req": "st-4-6",
            "stages": [
                {"id": "st-5-1", "kind": "morph", "forms": ["zaru_wo_enai"], "title": "古语未然形 · ざるを得ない", "level": "N1", "target_count": 5},
                {"id": "st-5-2", "kind": "syntax", "mode": "grammar", "title": "N1 书面硬核接续Ⅰ", "level": "N1", "target_count": 5},
                {"id": "st-5-3", "kind": "syntax", "mode": "grammar", "title": "N1 书面硬核接续Ⅱ", "level": "N1", "target_count": 5},
                {"id": "st-5-4", "kind": "syntax", "mode": "surgery", "title": "古籍修复学术长句", "level": "N1", "target_count": 3},
                {"id": "st-5-5", "kind": "syntax", "mode": "surgery", "title": "双重否定与慎重主张", "level": "N1", "target_count": 3},
                {"id": "st-5-6", "kind": "syntax", "mode": "surgery", "title": "紫宸京都 · 终极试炼", "level": "N1", "target_count": 4, "is_boss": True},
            ],
        },
    ]
    write_json("chapters.json", chapters)


def main():
    build_kana()
    build_verbs_core()
    # Build extra Chinese gloss map from verbs_core & pitch_pairs
    zh_extra = {}
    with open(DATA_DIR / "verbs_core.json", encoding="utf-8") as f:
        for vb in json.load(f):
            if vb.get("surface") and vb.get("meaning"):
                zh_extra[vb["surface"]] = vb["meaning"]
    with open(DATA_DIR / "kana.json", encoding="utf-8") as f:
        for pp in json.load(f).get("pitch_pairs", []):
            if pp.get("word") and pp.get("meaning"):
                zh_extra[pp["word"]] = pp["meaning"].split("（")[0]
    build_vocab(zh_extra)
    build_grammar()
    build_sentences()
    build_chapters()
    print("[DONE] All JP offline DB files generated successfully.")


if __name__ == "__main__":
    main()
