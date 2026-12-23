// 由 manual/embed.py 從 manual/manual.json 產生,不要直接改這個檔案。
let manualJSON = #"""
{
  "title": "手掣使用說明",
  "subtitle": "8BitDo Ultimate 2 Wireless",
  "sections": [
    {
      "id": "quick", "icon": "bolt.fill", "title": "快速查閱",
      "summary": "最常用的按鍵組合,一頁看完。",
      "blocks": [
        {"type": "combos", "title": "開關機", "rows": [
          {"seq": [{"k": "Home", "how": "按一下"}], "does": "開機"},
          {"seq": [{"k": "Home", "how": "按住 3 秒"}], "does": "關機"},
          {"seq": [{"k": "Home", "how": "按住 8 秒"}], "does": "強制關機(當機時用)"}
        ]},
        {"type": "combos", "title": "連發", "rows": [
          {"seq": [{"k": "要連發的鍵", "how": "按住"}, {"k": "★", "how": "按一下"}], "does": "開啟連發(按住才連發)"},
          {"seq": [{"k": "要連發的鍵", "how": "按住"}, {"k": "★", "how": "按兩下"}], "does": "開啟自動連發(不用按住)"},
          {"seq": [{"k": "已設定的鍵", "how": "按住"}, {"k": "★", "how": "按一下"}], "does": "取消連發"}
        ]},
        {"type": "combos", "title": "額外按鍵(L4 / R4 / PL / PR)", "rows": [
          {"seq": [{"k": "L4 / R4 / PL / PR", "how": "按住"}, {"k": "想指定的鍵", "how": "按住"}, {"k": "■", "how": "按一下"}], "does": "把那個鍵的功能指定給額外按鍵"},
          {"seq": [{"k": "L4 / R4 / PL / PR", "how": "按住"}, {"k": "■", "how": "按一下"}], "does": "清除額外按鍵的功能"}
        ]},
        {"type": "combos", "title": "燈效", "rows": [
          {"seq": [{"k": "★", "how": "按一下"}], "does": "切換燈效:光跡 → 火環 → 彩虹環 → 關閉"},
          {"seq": [{"k": "★", "how": "按住"}, {"k": "十字鍵 ↑ / ↓", "how": "按"}], "does": "調亮度(光跡、彩虹環)或速度(火環)"},
          {"seq": [{"k": "★", "how": "按住"}, {"k": "十字鍵 ← / →", "how": "按"}], "does": "換顏色"}
        ]},
        {"type": "combos", "title": "校準與配對", "rows": [
          {"seq": [{"k": "LB"}, {"k": "RB"}, {"k": "−"}, {"k": "+", "how": "一起按住 8 秒"}], "does": "進入搖桿和扳機校準"},
          {"seq": [{"k": "−"}, {"k": "+", "how": "一起按住 5 秒"}], "does": "開啟或關閉零死區模式"},
          {"seq": [{"k": "配對鍵", "how": "按住 3 秒"}], "does": "進入配對模式(狀態燈快閃)"}
        ]}
      ]
    },
    {
      "id": "layout", "icon": "gamecontroller.fill", "title": "認識手掣",
      "summary": "每個按鍵、開關和指示燈在哪裡。",
      "blocks": [
        {"type": "table", "title": "正面", "rows": [
          ["Home 鍵", "中間最上方。開關機"],
          ["狀態燈", "就在 Home 鍵上。快閃是配對中,長亮是已連接"],
          ["− 鍵 / + 鍵", "Home 鍵左右兩邊(即 View / Menu,或 Select / Start)"],
          ["■ 方形鍵", "Home 鍵左下方。用來設定額外按鍵"],
          ["★ 星鍵", "Home 鍵右下方。用來設定連發和切換燈效"],
          ["映射燈", "■ 和 ★ 之間的小燈。按下設了連發或自訂功能的鍵時會閃"],
          ["設定檔鍵", "映射燈下方的橫條鍵。切換自訂設定檔"],
          ["設定檔燈", "設定檔鍵下方的三顆小燈。顯示目前用的是哪個設定檔"],
          ["左搖桿、右搖桿", "按下去是 L3 / R3。搖桿外圍的燈環叫火環"],
          ["十字鍵、A B X Y", "與一般手掣相同"]
        ]},
        {"type": "table", "title": "頂部", "rows": [
          ["LB、RB", "肩鍵"],
          ["LT、RT", "扳機"],
          ["L4、R4", "LB、RB 內側的小鍵,可以自訂功能"],
          ["USB-C 插口", "中間。充電和有線連接"],
          ["電源燈", "USB-C 插口旁。顯示電量和充電狀態"],
          ["配對鍵", "USB-C 插口旁的小圓鍵"]
        ]},
        {"type": "table", "title": "背面", "rows": [
          ["PL、PR", "左右兩片背鍵,可以自訂功能"],
          ["模式開關", "中間。撥到藍牙標誌是藍牙模式,撥到 2.4G 是接收器模式"],
          ["扳機模式開關", "左右各一個,分別切換 LT 和 RT 的手感"]
        ]},
        {"type": "table", "title": "充電座", "rows": [
          ["接收器收納槽", "2.4G 接收器可以收在充電座裡"],
          ["充電燈", "充電座上的橫條燈"]
        ]}
      ]
    },
    {
      "id": "connect", "icon": "dot.radiowaves.left.and.right", "title": "開關機與連接",
      "summary": "2.4G 接收器、USB 線、藍牙三種接法。",
      "blocks": [
        {"type": "combos", "title": "開關機", "rows": [
          {"seq": [{"k": "Home", "how": "按一下"}], "does": "開機"},
          {"seq": [{"k": "Home", "how": "按住 3 秒"}], "does": "關機"},
          {"seq": [{"k": "Home", "how": "按住 8 秒"}], "does": "強制關機"}
        ]},
        {"type": "steps", "title": "2.4G 接收器(Windows)", "items": [
          "把背面的模式開關撥到 2.4G。",
          "把 2.4G 接收器插到電腦的 USB 口。",
          "按 Home 鍵開機。",
          "等電腦認到手掣。"
        ]},
        {"type": "steps", "title": "USB 線(Windows)", "items": [
          "用 USB 線把手掣接到電腦,等電腦認到手掣。"
        ]},
        {"type": "steps", "title": "藍牙(Android、Apple 裝置)", "items": [
          "把背面的模式開關撥到藍牙。",
          "按 Home 鍵開機。",
          "按住配對鍵 3 秒進入配對模式,狀態燈會快閃。只有第一次需要這樣做。",
          "在裝置的藍牙設定裡選「8BitDo Ultimate 2 Wireless」。狀態燈長亮就是連上了。"
        ]},
        {"type": "steps", "title": "接收器連不上時:重新配對", "items": [
          "把模式開關撥到 2.4G。",
          "按 Home 鍵開機。",
          "按住配對鍵 3 秒,狀態燈開始快閃。",
          "把 2.4G 接收器插到電腦的 USB 口。",
          "等手掣自動與接收器配對,狀態燈長亮就是成功。"
        ]},
        {"type": "table", "title": "官方支援的系統", "rows": [
          ["Windows", "10(1903)或以上。2.4G 接收器或 USB 線"],
          ["Android", "13.0 或以上。藍牙"],
          ["Apple", "iOS、iPadOS、tvOS、macOS、visionOS 26 或以上。藍牙"],
          ["SteamOS", "3.7.13 或以上"]
        ]},
        {"type": "note", "style": "info", "text": "一個接收器同一時間只能連一隻手掣。"},
        {"type": "note", "style": "warn", "text": "要用這個程式改設定,手掣必須用 2.4G 接收器或 USB 線連接。藍牙沒有設定通道,改不了。"}
      ]
    },
    {
      "id": "turbo", "icon": "repeat", "title": "連發",
      "summary": "按住一個鍵就自動連按。",
      "blocks": [
        {"type": "combos", "title": "連發(按住才連發)", "rows": [
          {"seq": [{"k": "要連發的鍵", "how": "按住"}, {"k": "★", "how": "按一下"}], "does": "開啟。之後按住那個鍵就會連發"},
          {"seq": [{"k": "那個鍵", "how": "按住"}, {"k": "★", "how": "按一下"}], "does": "取消,映射燈熄滅"}
        ]},
        {"type": "combos", "title": "自動連發(不用按住)", "rows": [
          {"seq": [{"k": "要連發的鍵", "how": "按住"}, {"k": "★", "how": "按兩下"}], "does": "開啟。那個鍵會自己一直連發"},
          {"seq": [{"k": "那個鍵", "how": "按住"}, {"k": "★", "how": "按一下"}], "does": "取消,映射燈熄滅"}
        ]},
        {"type": "bullets", "items": [
          "十字鍵、Home 鍵、左右搖桿不能設連發。",
          "按下設了連發的鍵時,映射燈會一直閃。",
          "這樣設的連發不會保存:手掣關機或斷線後就會消失。"
        ]}
      ]
    },
    {
      "id": "extra", "icon": "square.grid.2x2", "title": "額外按鍵 L4 / R4 / PL / PR",
      "summary": "不開軟件,直接在手掣上指定功能。",
      "blocks": [
        {"type": "combos", "title": "指定功能", "rows": [
          {"seq": [{"k": "L4 / R4 / PL / PR", "how": "按住其中一個"}, {"k": "想指定的鍵", "how": "按住"}, {"k": "■", "how": "按一下"}], "does": "之後按這個額外按鍵,就等於按了那個鍵"}
        ]},
        {"type": "combos", "title": "清除功能", "rows": [
          {"seq": [{"k": "L4 / R4 / PL / PR", "how": "按住其中一個"}, {"k": "■", "how": "按一下"}], "does": "這個額外按鍵變回沒有功能"}
        ]},
        {"type": "bullets", "items": [
          "可以指定一個鍵,也可以同時指定幾個鍵(一起按住再按 ■)。",
          "左右搖桿不能指定給額外按鍵。",
          "按下設了功能的額外按鍵時,映射燈會一直閃。"
        ]},
        {"type": "note", "style": "info", "text": "在這個程式的按鍵頁也可以設定這四個鍵,而且選擇更多,例如搖桿方向、連發。"}
      ]
    },
    {
      "id": "lights", "icon": "lightbulb.fill", "title": "燈效",
      "summary": "搖桿燈環的模式、亮度、顏色和速度。",
      "blocks": [
        {"type": "combos", "title": "切換燈效", "rows": [
          {"seq": [{"k": "★", "how": "按一下"}], "does": "光跡 → 火環 → 彩虹環 → 關閉,循環切換"}
        ]},
        {"type": "combos", "title": "亮度(只限光跡和彩虹環)", "rows": [
          {"seq": [{"k": "★", "how": "按住"}, {"k": "十字鍵 ↑", "how": "按"}], "does": "調亮"},
          {"seq": [{"k": "★", "how": "按住"}, {"k": "十字鍵 ↓", "how": "按"}], "does": "調暗"}
        ]},
        {"type": "combos", "title": "顏色", "rows": [
          {"seq": [{"k": "★", "how": "按住"}, {"k": "十字鍵 →", "how": "按"}], "does": "下一個顏色"},
          {"seq": [{"k": "★", "how": "按住"}, {"k": "十字鍵 ←", "how": "按"}], "does": "上一個顏色"}
        ]},
        {"type": "combos", "title": "速度(只限火環)", "rows": [
          {"seq": [{"k": "★", "how": "按住"}, {"k": "十字鍵 ↑", "how": "按"}], "does": "加快"},
          {"seq": [{"k": "★", "how": "按住"}, {"k": "十字鍵 ↓", "how": "按"}], "does": "減慢"}
        ]},
        {"type": "note", "style": "warn", "text": "燈效會閃爍。有癲癇或對閃光敏感的人,使用前請先把燈效關掉。"}
      ]
    },
    {
      "id": "profiles", "icon": "person.2.fill", "title": "設定檔",
      "summary": "手掣內可以存三組自訂設定。",
      "blocks": [
        {"type": "bullets", "items": [
          "手掣可以存三個自訂設定檔,每個有自己的按鍵映射、搖桿、扳機和震動設定。",
          "設定檔用這個程式建立和修改,寫入後存在手掣裡,拿到別的電腦也照樣生效。",
          "用手掣上的設定檔鍵切換;下方的設定檔燈顯示目前用的是哪一個。",
          "還沒建立任何設定檔時,手掣用的是原廠預設。"
        ]},
        {"type": "note", "style": "info", "text": "官方說明書沒有寫設定檔鍵的操作細節。以上是根據設定軟件的行為整理的。"}
      ]
    },
    {
      "id": "battery", "icon": "battery.75", "title": "電量與充電",
      "summary": "續航、充電時間、電源燈和自動關機。",
      "blocks": [
        {"type": "table", "title": "電池", "rows": [
          ["容量", "內置 1000 mAh"],
          ["藍牙連接", "約可用 25 小時"],
          ["2.4G 連接", "約可用 20 小時"],
          ["充滿需要", "約 4 小時"]
        ]},
        {"type": "table", "title": "電源燈", "rows": [
          ["電源燈閃爍", "電量低"],
          ["電源燈長亮", "正在充電"],
          ["電源燈熄滅", "已充滿"]
        ]},
        {"type": "bullets", "title": "自動關機", "items": [
          "開機後 1 分鐘內連不上,會自動關機。",
          "連上後 15 分鐘沒有任何操作,會自動關機。",
          "用 USB 線連接時不會自動關機。"
        ]},
        {"type": "bullets", "title": "充電座", "items": [
          "把手掣放上充電座就會充電;拿起來會自動重新連接。",
          "2.4G 接收器可以留在充電座的收納槽裡,再把充電座用 USB 線接到電腦。官方說這樣訊號更好、延遲更低。"
        ]}
      ]
    },
    {
      "id": "calibrate", "icon": "scope", "title": "校準與死區",
      "summary": "搖桿漂移或扳機不準時先試這裡。",
      "blocks": [
        {"type": "steps", "title": "校準搖桿和扳機", "items": [
          "手掣開機的狀態下,同時按住 LB + RB + − + + 共 8 秒,進入校準模式,狀態燈開始閃。",
          "把兩支搖桿推到盡頭,慢慢轉 2 至 3 圈。",
          "把兩個扳機慢慢按到底 2 至 3 次。",
          "再按一次 LB + RB + − + +,完成校準。"
        ]},
        {"type": "combos", "title": "零死區模式", "rows": [
          {"seq": [{"k": "−"}, {"k": "+", "how": "一起按住 5 秒"}], "does": "開啟或關閉零死區模式(手掣要先開機)"}
        ]},
        {"type": "note", "style": "info", "text": "想細調死區大小,用這個程式的搖桿頁:調大「內死區」可以消除漂移。"}
      ]
    },
    {
      "id": "triggers", "icon": "l2.rectangle.roundedtop", "title": "扳機模式",
      "summary": "線性扳機和短鍵程之間切換。",
      "blocks": [
        {"type": "bullets", "items": [
          "背面左右各有一個扳機模式開關,分別管 LT 和 RT。",
          "一邊是線性模式(霍爾感應):按多深就輸出多少。",
          "另一邊是非線性模式:有段落感,像按鍵一樣一按即觸發。"
        ]},
        {"type": "note", "style": "info", "text": "在這個程式的扳機頁,還可以設定扳機從哪裡開始有反應、按到哪裡算到底。"}
      ]
    },
    {
      "id": "advanced", "icon": "wrench.and.screwdriver.fill", "title": "進階:開機模式",
      "summary": "DInput、Switch 模式。非官方資料。",
      "blocks": [
        {"type": "note", "style": "warn", "text": "這一頁不是來自 8BitDo 官方說明書,而是開源專案 8bitdo-ultimate2-linux 的作者在自己的手掣上試出來的(韌體 1.10)。未在這隻手掣上逐項驗證。"},
        {"type": "combos", "title": "經 2.4G 接收器開機時", "rows": [
          {"seq": [{"k": "Home", "how": "只按它開機"}], "does": "XInput 模式(平常用的模式,可以改設定)"},
          {"seq": [{"k": "B", "how": "按住"}, {"k": "Home", "how": "開機"}], "does": "DInput 模式:每個鍵都各自回報,但不能讀寫設定"},
          {"seq": [{"k": "Y", "how": "按住"}, {"k": "Home", "how": "開機"}], "does": "Switch 模式:接收器會被認作 Switch Pro 手掣,也不能讀寫設定"}
        ]},
        {"type": "bullets", "items": [
          "要回到 XInput,關掉手掣,只按 Home 鍵再開機(不要同時按住 A、B、X 或 Y)。",
          "Switch 模式下,在 XInput 寫好的自訂設定檔和巨集仍然生效。",
          "藍牙模式下,手掣不套用自訂設定檔,設定檔鍵也不會切換。"
        ]}
      ]
    },
    {
      "id": "faq", "icon": "questionmark.circle.fill", "title": "常見問題",
      "summary": "官方問答,加上使用這個程式的注意事項。",
      "blocks": [
        {"type": "table", "title": "官方問答", "rows": [
          ["一個接收器可以連幾隻手掣?", "只能連一隻。"],
          ["燈效可以改嗎?", "可以,用手掣上的 ★ 鍵組合,或官方的 Ultimate Software V2。"],
          ["搖桿是什麼類型?", "TMR 搖桿。"],
          ["Windows 和 Android 上能用體感嗎?", "可以,用官方軟件把體感設成左搖桿或右搖桿。"],
          ["支援手機版的官方軟件嗎?", "不支援,只支援 Windows / macOS 版的 Ultimate Software V2。"]
        ]},
        {"type": "table", "title": "用這個程式時", "rows": [
          ["改了設定但沒有效果?", "設定屬於某一個設定檔。用手掣上的設定檔鍵切換到那個設定檔才會生效。"],
          ["程式說讀不到手掣?", "確認手掣已開機,並且是用 2.4G 接收器或 USB 線連接;不行就重新插拔。"],
          ["用藍牙連著,為什麼改不了?", "手掣在藍牙下沒有設定通道。改用接收器或 USB 線。"],
          ["改壞了怎麼辦?", "程式每次寫入前都會自動備份,可以從備份還原。"]
        ]}
      ]
    },
    {
      "id": "safety", "icon": "exclamationmark.triangle.fill", "title": "安全須知",
      "summary": "官方說明書的安全提示。",
      "blocks": [
        {"type": "bullets", "items": [
          "只使用原廠提供的電池、充電器和配件。使用非原廠認可的配件引起的安全問題,廠方不負責。",
          "不要自行拆開、改裝或修理手掣,可能造成嚴重受傷;擅自改動也會令保養失效。",
          "不要擠壓、拆解、刺穿或改裝手掣和電池,這些行為有危險。",
          "產品有細小零件,可能造成哽塞,不適合三歲以下兒童。",
          "產品有閃爍的燈光。有癲癇或對閃光敏感的人,使用前請先關掉燈效。",
          "線材可能絆倒人或纏住,請遠離通道、兒童和寵物。",
          "如果感到頭暈、視覺異常或肌肉抽搐,請立即停止使用並求醫。"
        ]}
      ]
    }
  ],
  "sources": [
    "8BitDo 官方說明書:Ultimate 2 Wireless Controller(英文版 PDF)",
    "8BitDo 官方問答:support.8bitdo.com/faq/ultimate-2-wireless-controller.html",
    "8BitDo 產品頁:8bitdo.com/ultimate-2-wireless-controller",
    "進階一頁:開源專案 MiguelSanzBr/8bitdo-ultimate2-linux 的文件"
  ]
}
"""#
