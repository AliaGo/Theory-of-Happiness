import SwiftUI
import UIKit

private struct SamuraiProfile: Identifiable {
    let id: String
    let name: String
    let years: String
    let title: String
    let region: String
    let introduction: String
    let achievement: String
    var imageName: String { "samurai_" + id }

    static let all: [SamuraiProfile] = [
        .init(id: "tokugawa_ieyasu", name: "德川家康", years: "1543–1616", title: "江戶幕府的奠基者", region: "三河・關東", introduction: "出身三河，歷經與織田、豐臣政權的合作與競爭，逐步建立勢力。以耐心、外交與長期布局聞名。", achievement: "1600 年在關原之戰獲勝，1603 年就任征夷大將軍，開創江戶幕府。"),
        .init(id: "toyotomi_hideyoshi", name: "豐臣秀吉", years: "約 1537–1598", title: "完成天下統一", region: "尾張・大坂", introduction: "從織田信長麾下崛起，在本能寺之變後取得政權主導地位。擅長調度軍隊、築城與政治交涉。", achievement: "1590 年攻下小田原，完成日本統一；推行太閤檢地與刀狩，並發動侵略朝鮮的戰爭。"),
        .init(id: "oda_nobunaga", name: "織田信長", years: "1534–1582", title: "推動統一的革新者", region: "尾張・近畿", introduction: "以尾張為根據地，透過軍事征服與政治改革擴張勢力，成為戰國後期統一進程的關鍵人物。", achievement: "桶狹間之戰擊敗今川義元，1573 年終結足利義昭的幕府統治；1582 年於本能寺之變身亡。"),
        .init(id: "date_masamune", name: "伊達政宗", years: "1567–1636", title: "奧州獨眼龍", region: "奧州・仙台", introduction: "年輕時繼承伊達家，積極擴大東北勢力。後臣服於豐臣秀吉，並在德川政權下經營仙台藩。", achievement: "建立仙台城與城下町，促進領地發展，並派遣支倉常長參與慶長遣歐使節。"),
        .init(id: "chosokabe_motochika", name: "長宗我部元親", years: "1539–1599", title: "土佐的戰國大名", region: "土佐・四國", introduction: "以土佐為根據地，率領結合農業與軍事職能的一領具足勢力，逐步將影響力擴及四國。", achievement: "統一土佐並大幅擴張四國領地；1585 年臣服豐臣秀吉後保有土佐。"),
        .init(id: "akechi_mitsuhide", name: "明智光秀", years: "約 1528–1582", title: "本能寺之變的關鍵人物", region: "丹波・近江", introduction: "織田信長的重要家臣，參與近畿攻略與領地治理。其早年經歷與出生年份仍有不同說法。", achievement: "完成丹波攻略；1582 年發動本能寺之變，隨後於山崎之戰敗給羽柴秀吉。"),
        .init(id: "uesugi_kenshin", name: "上杉謙信", years: "1530–1578", title: "越後之龍", region: "越後・北陸", introduction: "原名長尾景虎，後繼承上杉姓與關東管領職位。以軍事能力聞名，長期與武田信玄爭奪信濃勢力範圍。", achievement: "多次與武田軍交戰於川中島，並向關東與北陸拓展勢力。"),
        .init(id: "sanada_yukimura", name: "真田幸村", years: "1567–1615", title: "大坂之陣的名將", region: "信濃・大坂", introduction: "本名真田信繁，「幸村」是後世廣為流傳的稱呼。真田昌幸之子，在大坂之陣中支持豐臣家。", achievement: "大坂冬之陣築起真田丸抵禦德川軍；夏之陣奮戰後戰死，成為後世軍記與故事中的知名武將。"),
        .init(id: "takeda_shingen", name: "武田信玄", years: "1521–1573", title: "甲斐之虎", region: "甲斐・信濃", introduction: "甲斐武田家的當主，透過軍事、外交與領地治理建立強大勢力，與上杉謙信形成著名的競爭關係。", achievement: "拓展信濃領地，推動治水與領國治理；1572 年於三方原之戰擊敗德川家康軍。"),
        .init(id: "mori_motonari", name: "毛利元就", years: "1497–1571", title: "中國地方的謀略家", region: "安藝・中國地方", introduction: "從安藝地方勢力崛起，運用聯盟、外交與軍事策略，在大內、尼子等勢力之間擴張毛利家。", achievement: "1555 年於嚴島之戰擊敗陶晴賢，奠定毛利家在中國地方的地位；「三矢之訓」是後世知名傳說。")
    ]
}

/// 人物故事由史蹟資料與博物館介紹整理，傳說另行標示。
private struct SamuraiArticle {
    let life: [String]
    let storyTitle: String
    let story: String
    let references: [(title: String, url: String)]

    static let articles: [String: SamuraiArticle] = [
        "tokugawa_ieyasu": .init(
            life: [
                "德川家康出生於三河岡崎，幼年先後在織田氏與今川氏的勢力下度過。今川義元在桶狹間之戰身亡後，他逐漸掌握三河的主導權，並與織田信長結盟。",
                "家康參與姊川、長篠等戰役，也曾在三方原敗於武田信玄。信長死後，他與羽柴秀吉在小牧、長久手交戰，後來臣服於豐臣政權，並於1590年移往關東。",
                "秀吉死後，諸大名之間的對立加深。家康在1600年關原之戰後掌握政治主導權，1603年成為征夷大將軍；大坂之陣後，豐臣家滅亡。1616年，家康在駿府去世。"
            ], storyTitle: "從岡崎到江戶", story: "家康的一生跨越戰國與江戶初期。他以三河為起點，在結盟、敗戰與移封中調整策略；江戶後來成為幕府所在地，也逐漸發展為大型城下町。",
            references: [("岡崎市：家康與豐臣氏", "https://www.city.okazaki.lg.jp/kanko/event/1009558/1017416.html")]),
        "toyotomi_hideyoshi": .init(
            life: [
                "豐臣秀吉出身尾張，早年經歷與出生年份存在不同說法。他在織田信長麾下逐漸受到重用，參與近畿與中國地方的軍事行動。",
                "1582年本能寺之變後，秀吉在山崎之戰擊敗明智光秀，逐步取得織田家政權的主導地位。1590年小田原之戰後，後北條氏降服，秀吉政權完成對全國大名的統合。",
                "秀吉推行檢地與刀狩，加強土地與身分管理；他也於1592年、1597年兩度發動侵略朝鮮的戰爭，造成朝鮮半島重大傷亡與破壞。秀吉於1598年去世。"
            ], storyTitle: "從尾張走向天下", story: "秀吉由織田家家臣成為全國政權的領導者，後世常以「出世」形容他的人生。名古屋市博物館也提醒，秀吉的形象長期與傳說交織，理解其生平仍需回到文書與史料。",
            references: [("名古屋市博物館：豐臣家文書", "https://www.museum.city.nagoya.jp/collection/data/data_94/index.html"), ("名古屋市博物館：慶長朝鮮出兵", "https://www.museum.city.nagoya.jp/exhibition/owari_joyubi_news/tyousensyuppei/index.html")]),
        "oda_nobunaga": .init(
            life: [
                "織田信長出身尾張。1560年桶狹間之戰中，今川義元遭織田軍擊敗身亡，信長的勢力隨後逐步擴張。1567年，他取得稻葉山城，以岐阜為據點。",
                "1568年，信長擁立足利義昭入京；雙方後來決裂，義昭於1573年離開京都，室町幕府的政治秩序走向終結。信長也與各地大名、寺院勢力交戰，包括1571年對比叡山延曆寺的燒討。",
                "1576年起，信長以安土城為新的政治據點。1582年，他在京都本能寺遭家臣明智光秀襲擊而死，史稱本能寺之變。"
            ], storyTitle: "城名與天下", story: "取得稻葉山城後，信長以「岐阜」作為新據點的名稱。從岐阜到安土，城郭不只是防禦設施，也成為展示權力與經營城下町的舞台。",
            references: [("岐阜市：岐阜城歷代城主", "https://www.city.gifu.lg.jp/kankoubunka/kankou/1013051/1005097/1034742/1034737.html"), ("京都市：本能寺之變", "https://www.city.kyoto.lg.jp/bunshi/page/0000167824.html")]),
        "date_masamune": .init(
            life: [
                "伊達政宗生於出羽米澤，年輕時繼承伊達家。兒時失去一眼的形象與其戰國時期的活躍，使他在後世廣為人知。",
                "他與東北各方勢力交戰並擴張領地，1590年向豐臣秀吉臣服；關原之戰後，則在德川政權下經營仙台藩。1601年前後，政宗將政治據點移至仙台，整備城下町並推動新田開發。",
                "政宗也關心海外交流。1613年，他派支倉常長等人組成慶長遣歐使節，前往墨西哥、歐洲。政宗於1636年去世。"
            ], storyTitle: "遠航歐洲的使節", story: "使節經太平洋前往墨西哥，再遠赴西班牙與羅馬，希望促成直接貿易並請求派遣傳教士。使節歸國時，日本的禁教政策已趨嚴格，交流環境也發生變化。",
            references: [("仙台市博物館：支倉常長與慶長遣歐使節", "https://www.city.sendai.jp/museum/shuzohin/shuzohin/shuzohin-23.html")]),
        "chosokabe_motochika": .init(
            life: [
                "長宗我部元親生於土佐岡豐城，是長宗我部國親之子。1560年初陣後不久繼承家督，並以岡豐城為根據地與土佐各地勢力交戰。",
                "元親於1575年前後統一土佐，之後向四國其他地區擴張；1585年豐臣秀吉發動四國征伐，元親降服，獲准保有土佐。",
                "1586年戶次川之戰中，他失去長子信親。晚年除參與豐臣政權的軍事行動，也進行領內檢地、制定法令，並將居城移至浦戶。元親於1599年去世。"
            ], storyTitle: "初陣的傳說", story: "高知當地流傳，元親年少時性情溫和，被稱為「姬若子」，直到初陣時的表現才讓周圍的人改觀。這是後世廣為流傳的人物故事，細節不宜全部視為可確定的史實。",
            references: [("高知市：長宗我部元親", "https://www.city.kochi.kochi.jp/site/kanko/motochika.html"), ("高知市：長宗我部元親墓", "https://www.city.kochi.kochi.jp/soshiki/90/cas-pref-2400500.html")]),
        "akechi_mitsuhide": .init(
            life: [
                "明智光秀的出生年份及早年經歷仍有不同說法。進入織田信長勢力後，他參與近畿的軍事與政治事務，並成為信長的重要家臣。",
                "光秀受命攻略丹波，並與近江坂本城等據點有密切關係。丹波的山城與周山城跡，也留下他活動的歷史痕跡。",
                "1582年，光秀率軍襲擊京都本能寺，信長在事變中身亡。此後光秀於山崎之戰敗給羽柴秀吉，撤退途中遇害；關於他發動事變的動機，至今仍有多種解釋。"
            ], storyTitle: "謎團中的本能寺", story: "本能寺之變改變了織田政權的走向，也使光秀成為後世反覆討論的人物。個人恩怨、政治局勢等不同動機說法流傳甚廣，但目前難以確定單一原因。",
            references: [("京都市：光秀與京", "https://www.city.kyoto.lg.jp/bunshi/page/0000167824.html"), ("京都市：明智薮", "https://www2.city.kyoto.lg.jp/somu/rekishi/fm/ishibumi/html/hu008.html")]),
        "uesugi_kenshin": .init(
            life: [
                "上杉謙信原名長尾景虎，以越後春日山城為據點。後來繼承上杉姓，並就任關東管領，在越後與關東的政治局勢中發揮影響力。",
                "為爭奪信濃的勢力範圍，謙信與甲斐的武田信玄多次在川中島一帶對峙。1561年的第四次戰事尤其激烈；兩人的競爭也成為後世戰國史的重要題材。",
                "謙信除了參與關東戰事，也向越中與能登活動。他於1578年去世，身後家中發生繼承爭奪，史稱御館之亂。"
            ], storyTitle: "傳說中的一騎討", story: "軍記作品流傳著謙信騎馬衝入武田本陣，以刀攻向信玄、信玄用軍配招架的故事。長野市立博物館指出，這個場面見於後世的《甲陽軍鑑》；是否真實發生仍不能確定。",
            references: [("上越市史：上杉謙信與其時代", "https://www.city.joetsu.niigata.jp/soshiki/koubunsho/koubunsyokan-shishi-tushi-02.html"), ("長野市立博物館：川中島公園", "https://www.city.nagano.nagano.jp/museum/other/park.html")]),
        "sanada_yukimura": .init(
            life: [
                "真田幸村在同時代史料中多稱真田信繁，是信濃武將真田昌幸之子。真田家在武田、上杉與德川等勢力之間周旋，上田城是家族的重要據點。",
                "1600年關原之戰前後，信繁與父親昌幸屬於西軍一方，兄長信之則在東軍。戰後，昌幸與信繁被送往紀伊九度山生活，昌幸後來在當地去世。",
                "1614年信繁進入大坂城，協助豐臣方抵抗德川軍；大坂冬之陣中，他在城南設置真田丸。1615年大坂夏之陣，信繁於戰事中身亡。"
            ], storyTitle: "真田丸與後世形象", story: "真田丸是大坂城南側的防禦據點，並在冬之陣中成為重要戰場。信繁其後的奮戰，讓他在軍記、戲劇與小說裡留下鮮明形象；「幸村」也是後世廣為流傳的稱呼。",
            references: [("上田市：真田氏與城郭文化財", "https://www.city.ueda.nagano.jp/uploaded/attachment/76932.pdf"), ("上田市：真田一族年表", "https://www.city.ueda.nagano.jp/uploaded/attachment/12630.pdf")]),
        "takeda_shingen": .init(
            life: [
                "武田信玄名晴信，出生於甲斐武田家。1541年，他在家中政變後掌握家督，逐步向信濃擴張，並與各地勢力結盟或交戰。",
                "信玄在信濃的進軍，使他與越後的上杉謙信於1553年至1564年間多次在川中島對峙。1572年，他在三方原之戰擊敗德川家康一方的軍隊。",
                "除了軍事活動，信玄也以領國經營與治水受到關注。1573年，他在西進途中去世，武田家由兒子勝賴繼承。"
            ], storyTitle: "風林火山", story: "武田軍旗常與「風林火山」聯繫在一起，語句源自《孫子》的軍事思想。川中島的一騎討則屬於著名軍記故事，不能把後世描寫的每個細節都當成已獲證實的戰場紀錄。",
            references: [("長野市立博物館：川中島合戰", "https://www.city.nagano.nagano.jp/museum/josetsu/jyousetsu2f.html"), ("長野市：松代城歷史", "https://www.city.nagano.nagano.jp/n151100/contents/p006083.html")]),
        "mori_motonari": .init(
            life: [
                "毛利元就出身安藝的地方武士家族，以郡山城為根據地。他在大內、尼子等勢力相爭的環境中，透過聯盟、婚姻與軍事行動擴大毛利家的影響力。",
                "1555年嚴島之戰，元就擊敗陶晴賢；毛利家隨後進一步向中國地方擴張。元就的兒子分別承繼毛利、吉川與小早川等家，成為家族勢力的重要支柱。",
                "元就於1571年去世。他留下的書狀與相關城跡，讓後人得以觀察戰國時代家族、外交與領地經營的面貌。"
            ], storyTitle: "三支箭的傳說", story: "傳說元就以一支容易折斷、三支不易折斷的箭，勸告兒子們團結。安藝高田市指出，故事是否真實發生並不確定；元就寫給三子的教訓書則是討論這段傳說的重要線索。",
            references: [("安藝高田市：三矢之訓", "https://www.akitakata.jp/ja/shisei/section/soumu_soumu2/z275/koramu22/p936/"), ("安藝高田市歷史民俗博物館：毛利氏史跡", "https://www.akitakata.jp/ja/hakubutsukan/assets/mouri/")])
    ]
}

struct SamuraiIntroView: View {
    private let columns = [GridItem(.adaptive(minimum: 155), spacing: 16)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("亂世中的十位名將")
                        .font(.title2.bold())
                    Text("認識戰國至江戶初期的重要人物，探索他們的領地與事蹟。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("依作者選列，非歷史排名。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color("MyGreen1").opacity(0.1), in: RoundedRectangle(cornerRadius: 16))

                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(SamuraiProfile.all) { samurai in
                        NavigationLink {
                            SamuraiDetailView(samurai: samurai)
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                SamuraiPortrait(imageName: samurai.imageName, height: 150)
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(samurai.name).font(.headline)
                                    Text(samurai.years).font(.caption).foregroundStyle(.secondary)
                                    Text(samurai.title).font(.subheadline).foregroundStyle(Color("MyGreen1"))
                                }
                                .padding([.horizontal, .bottom], 12)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding()
        }
        .navigationTitle("戰國十大名將")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct SamuraiPortrait: View {
    let imageName: String
    let height: CGFloat

    var body: some View {
        GeometryReader { geometry in
            Group {
                if let portrait = UIImage(named: imageName) {
                    Image(uiImage: portrait)
                        .resizable()
                        .scaledToFill()
                } else {
                    ZStack {
                        Color("MyGreen1").opacity(0.12)
                        Image(systemName: "person.crop.square")
                            .font(.system(size: 44))
                            .foregroundStyle(Color("MyGreen1"))
                    }
                }
            }
            .frame(width: geometry.size.width, height: height)
            .clipped()
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

private struct SamuraiDetailView: View {
    let samurai: SamuraiProfile

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                SamuraiPortrait(imageName: samurai.imageName, height: 280)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 8) {
                    Text(samurai.name).font(.largeTitle.bold())
                    Text(samurai.title).font(.title3).foregroundStyle(Color("MyGreen1"))
                    Text(samurai.years).foregroundStyle(.secondary)
                    Label(samurai.region, systemImage: "map").font(.subheadline)
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text("人物介紹").font(.headline)
                    Text(samurai.introduction)
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text("代表事蹟").font(.headline)
                    Text(samurai.achievement)
                }
                if let article = SamuraiArticle.articles[samurai.id] {
                    articleContent(article)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        .navigationTitle(samurai.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func articleContent(_ article: SamuraiArticle) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 12) {
                Label("生平歷程", systemImage: "book.closed.fill")
                    .font(.headline)
                    .foregroundStyle(Color("MyGreen1"))
                ForEach(Array(article.life.enumerated()), id: \.offset) { _, paragraph in
                    Text(paragraph)
                        .font(.body)
                        .lineSpacing(5)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            VStack(alignment: .leading, spacing: 10) {
                Label("人物故事", systemImage: "sparkles")
                    .font(.headline)
                    .foregroundStyle(Color("MyGreen1"))
                Text(article.storyTitle).font(.subheadline.bold())
                Text(article.story)
                    .font(.subheadline)
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color("MyGreen1").opacity(0.08), in: RoundedRectangle(cornerRadius: 14))

            VStack(alignment: .leading, spacing: 8) {
                Text("參考資料").font(.headline)
                ForEach(article.references.indices, id: \.self) { index in
                    let reference = article.references[index]
                    if let url = URL(string: reference.url) {
                        Link(destination: url) {
                            Label(reference.title, systemImage: "arrow.up.right.square")
                                .font(.subheadline)
                        }
                    }
                }
                Text("史料與研究觀點可能更新；傳說與不確定事項已於文中標示。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    NavigationStack {
        SamuraiIntroView()
    }
}
