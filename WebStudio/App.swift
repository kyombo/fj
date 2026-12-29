import SwiftUI
import WebKit
import PhotosUI

typealias Row = [String: String]
extension Dictionary where Key == String, Value == String {
    subscript(s k: String) -> String {
        get { self[k] ?? "" }
        set { self[k] = newValue }
    }
}
struct Site: Codable, Identifiable {
    var id: UUID? = UUID()
    var f: Row = [:]
    var products: [Row] = []
    var items: [Row] = []
    var pages: [Row]? = []
}
final class Store: ObservableObject {
    @Published var sites: [Site] = [] { didSet { save() } }
    let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("sites.json")
    init() {
        let src = FileManager.default.fileExists(atPath: url.path) ? url : Bundle.main.url(forResource: "samples", withExtension: "json")
        if let u = src, let d = try? Data(contentsOf: u), var s = try? JSONDecoder().decode([Site].self, from: d) {
            for i in s.indices where s[i].id == nil { s[i].id = UUID() }
            sites = s
        }
    }
    func save() { try? JSONEncoder().encode(sites).write(to: url) }
}

func esc(_ s: String) -> String {
    s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;").replacingOccurrences(of: "'", with: "&#39;")
}
func page(_ s: Site) -> String {
    let kind = s.f[s: "template"]
    let shells = ["Orbit 3D": "orbit", "Kinetic": "kinetic", "Glass": "glass", "Cinematic": "cine", "Real Estate": "estate"]
    return design(s, shells[kind] ?? "editorial")
}
func res(_ n: String) -> String {
    guard let u = Bundle.main.url(forResource: n, withExtension: "txt") else { return "" }
    return (try? String(contentsOf: u)) ?? ""
}
func mixColor(_ a: String, _ b: String, _ t: Double) -> String {
    let x = Int(a.dropFirst(), radix: 16) ?? 0
    let y = Int(b.dropFirst(), radix: 16) ?? 0
    var out = "#"
    for sh in [16, 8, 0] {
        let v = Double((x >> sh) & 255) * (1 - t) + Double((y >> sh) & 255) * t
        out += String(format: "%02x", Int(v))
    }
    return out
}
func ph(_ u: String) -> String { u.isEmpty ? " ph" : "" }
func pic(_ u: String) -> String { u.isEmpty ? "" : " style='background-image:url(" + u + ")'" }
func em(_ t: String) -> String {
    var out = ""
    for (i, p) in t.components(separatedBy: "*").enumerated() {
        out += i % 2 == 1 ? "<em>" + esc(p) + "</em>" : esc(p)
    }
    return out
}
func design(_ s: Site, _ shell: String) -> String {
    func v(_ k: String) -> String { esc(s.f[s: k]) }
    var bg = "#ffffff", ink = "#111111", ac = "#1e6fd9"
    let t = s.f[s: "theme"]
    let mix = t.dropFirst(4).split(separator: ",").map(String.init)
    if t.hasPrefix("mix:") && mix.count == 3 { bg = mix[0]; ink = mix[1]; ac = mix[2] }
    let named = ["Green": "#1f9d55", "Orange": "#e8730c", "Purple": "#7b4bd8", "Red": "#d33a3a", "Teal": "#0e9aa7", "Gold": "#c9a227", "Rose": "#e0408b"]
    if let c = named[t] { ac = c }
    if ["Dark", "Midnight", "Charcoal"].contains(t) { bg = "#111114"; ink = "#f3f0ea" }
    let name = v("site_name")
    let wa = s.f[s: "whatsapp"].filter(\.isNumber)
    let cta = wa.isEmpty ? "mailto:" + v("email") : "https://wa.me/" + wa
    let ctaText = wa.isEmpty ? "Send an email" : "Chat on WhatsApp"
    func kindOf(_ k: String) -> [Row] { s.items.filter { $0[s: "kind"] == k } }
    var things: [(String, String, String)] = s.products.map { ($0[s: "name"], $0[s: "category"], $0[s: "image"]) }
    things += s.items.map { ($0[s: "title"], $0[s: "details"], $0[s: "image"]) }
    if things.isEmpty { things = [(s.f[s: "site_name"], "", "")] }
    let n = max(6, min(10, things.count))
    var ring = "", cube = "", slides = "", words = "", sec = ""
    for k in 0..<n {
        let it = things[k % things.count]
        ring += "<div class='face\(ph(it.2))' style='--i:\(k)'><div class='fi'\(pic(it.2))></div><b>\(esc(it.0))</b><span>\(esc(it.1))</span></div>"
        slides += "<div class='hzc'><div class='im\(ph(it.2))'\(pic(it.2))></div><b>\(esc(it.0))</b><span>\(esc(it.1))</span></div>"
        if k < 6 { cube += "<div class='cf f\(k + 1)'><b>\(esc(it.0))</b><span>\(esc(it.1))</span></div>" }
        words += "<span>\(esc(it.0))</span>"
    }
    let row = "<div>" + words + words + "</div>"
    var head = v("story_heading")
    if head.isEmpty { head = "About" }
    sec += "<section id='about'><div class='wrap'><div class='two'><div class='tx'><h2>\(em(s.f[s: "story_heading"].isEmpty ? "About" : s.f[s: "story_heading"]))</h2><p style='white-space:pre-line'>\(v("content"))</p></div><div class='ft'>"
    for f in kindOf("feature") { sec += "<div><h4>\(esc(f[s: "title"]))</h4><p>\(esc(f[s: "details"]))</p></div>" }
    sec += "</div></div></div></section>"
    let colls = kindOf("collection")
    if !colls.isEmpty {
        sec += "<section id='collections'><div class='wrap'><h2>Collections</h2><div class='cols'>"
        for c in colls { sec += "<div class='cc\(ph(c[s: "image"]))'\(pic(c[s: "image"]))><div><h4>\(esc(c[s: "title"]))</h4><p>\(esc(c[s: "details"]))</p></div></div>" }
        sec += "</div></div></section>"
    }
    if !s.products.isEmpty {
        sec += "<section id='offer'><div class='wrap'><h2>What we offer</h2><div class='pg'>"
        for p in s.products {
            let pname = esc(p[s: "name"])
            sec += "<div class='pc'><div class='pw'><div class='im\(ph(p[s: "image"]))'\(pic(p[s: "image"]))></div></div>"
            sec += "<div class='pi'><h5>\(pname)</h5><em>\(esc(p[s: "category"]))</em><b>\(v("currency")) \(esc(p[s: "price"]))</b>"
            sec += "<a class='ob' href='\(cta)'>Order now</a></div></div>"
        }
        sec += "</div></div></section>"
    }
    sec += "<section id='contact'><div class='wrap'><h2>Find us</h2><div class='ct'>"
    for (label, key) in [("Phone", "phone"), ("Email", "email"), ("Location", "location"), ("Hours", "hours")] {
        sec += "<div><small>\(label)</small>\(v(key))</div>"
    }
    sec += "</div></div></section>"
    for p in s.pages ?? [] {
        sec += "<section><div class='wrap'><div class='tx'><h2>\(esc(p[s: "title"]))</h2><p style='white-space:pre-line'>\(esc(p[s: "details"]))</p></div></div></section>"
    }
    var scenes = s.items.filter { $0[s: "kind"].contains("scene") }
    if scenes.isEmpty { scenes = [["title": s.f[s: "site_name"], "details": s.f[s: "tagline"], "image": s.f[s: "hero_image"]]] }
    var film = "", marq = "", gal = "", res = "", life = "", opts = "", social = "", facts = ""
    for (k, c) in scenes.enumerated() {
        film += "<div class='scene'><div class='m still'\(pic(c[s: "image"]))></div><div class='t\(k == 0 ? " first" : "")'><span class='ix'>\(k + 1) / \(scenes.count)</span><div class='hw'><h2>\(em(c[s: "title"]))</h2></div><p>\(esc(c[s: "details"]))</p></div></div>"
        marq += "<span>\(esc(c[s: "title"].replacingOccurrences(of: "*", with: "")))</span>"
    }
    for g in kindOf("lookbook") {
        gal += "<figure class='gi'><div class='gp'\(pic(g[s: "image"]))></div><figcaption><b>\(esc(g[s: "title"]))</b><span>\(esc(g[s: "details"]))</span></figcaption></figure>"
    }
    if !gal.isEmpty { gal = "<section class='hz' id='gallery'><div class='hzs'><div class='hzh'><h2>The <em>gallery.</em></h2></div><div class='trk'>" + gal + "</div></div></section>" }
    for (k, p) in s.products.enumerated() {
        let pn = esc(p[s: "name"])
        res += "<a class='res' href='#visit' data-n='\(pn)' data-img='\(p[s: "image"])'><span class='no'>\(k + 1)</span><span class='nm'>\(pn)</span><span class='sp'>\(esc(p[s: "category"])) \(v("currency")) \(esc(p[s: "price"]))</span></a>"
        opts += "<option>\(pn)</option>"
    }
    if !res.isEmpty { res = "<section class='rs' id='residences'><div class='hd'><h2>The <em>residences.</em></h2></div>" + res + "</section>" }
    for (k, c) in colls.enumerated() {
        life += "<article class='lf'><div class='li\(ph(c[s: "image"]))'\(pic(c[s: "image"]))></div><div class='lt'><span>\(k + 1)</span><h3>\(esc(c[s: "title"]))</h3><p>\(esc(c[s: "details"]))</p></div></article>"
    }
    if !life.isEmpty { life = "<div class='lf-h'><h2>Life <em>here.</em></h2></div><div class='lfw'>" + life + "</div>" }
    for c in kindOf("social") { social += "<a href='\(esc(c[s: "link"]))'>\(esc(c[s: "title"]))</a>" }
    for (label, key) in [("Phone", "phone"), ("Email", "email"), ("Location", "location"), ("Hours", "hours")] where !v(key).isEmpty {
        facts += "<li><small>\(label)</small>\(v(key))</li>"
    }
    let about = "<section id='about' class='cream'><div class='ab'><div class='abt'><h2>\(em(s.f[s: "story_heading"]))</h2><p style='white-space:pre-line'>\(v("content"))</p></div><div class='abi'\(pic(s.f[s: "story_image"]))></div></div></section>"
    var extra: [(String, String)] = []
    if shell == "cine" { extra = [("FILM", film), ("MARQ", marq), ("INFO", sec), ("N", String(scenes.count))] }
    if shell == "estate" {
        extra = [("FILM", film), ("MARQ", marq), ("INFO", facts), ("N", String(scenes.count)), ("INTRO", v("intro_text")),
            ("STATS", ""), ("ABOUT", about), ("GAL", gal), ("RES", res), ("LIFE", life), ("SOCIAL", social),
            ("OPTS", opts), ("WA", wa), ("MAIL", v("email")), ("VEYE", "By appointment")]
    }
    let fonts = "<link rel='stylesheet' href='https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&family=Instrument+Serif:ital@0;1&display=swap'>"
    let tokens: [(String, String)] = [
        ("BASECSS", res("base")), ("TITLE", name), ("DESC", v("description")), ("FONTS", fonts),
        ("A2", mixColor(ac, ink, 0.4)), ("A", ac), ("BGA", bg + "cc"), ("BG", bg), ("INK", ink),
        ("MUT", ink + "a3"), ("LN", ink + "22"), ("CARDBG", mixColor(bg, ink, 0.06)), ("ON", "#ffffff"), ("GLS", ink + "12"),
        ("NAME", name), ("NAV", "<a href='#about'>About</a><a href='#contact'>Contact</a>"),
        ("PILL", v("brand_line").isEmpty ? "" : "<span class='pill'>\(v("brand_line"))</span>"),
        ("H1", em(s.f[s: "tagline"])), ("LEAD", v("description")), ("CTAHREF", cta), ("CTATEXT", ctaText),
        ("SECHREF", "#about"), ("SECTEXT", "Our story"), ("PROOF", ""),
        ("YEAR", String(Calendar.current.component(.year, from: Date()))), ("FOOT", v("location")),
        ("N", String(n)), ("R", String(Int(100 / tan(Double.pi / Double(n))) + 18)),
        ("STRIP2", "<div class='mq'>" + row + "</div><div class='mq r'>" + row + "</div>"),
        ("STRIP", "<div class='strip'>" + row + "</div>"), ("CUBE", cube), ("RING", ring), ("STATS", ""),
        ("HZ", "<section class='hz' style='height:300vh'><div class='hzs'><h2>Selected <em>work</em></h2><div class='hzt'>" + slides + "</div></div></section>"),
        ("HMCLS", ph(s.f[s: "hero_image"])), ("HSHOW", ""), ("HMSTYLE", pic(s.f[s: "hero_image"])), ("ORBSTYLE", pic(s.f[s: "hero_image"])), ("CARD", ""), ("SECTIONS", sec)
    ]
    var out = res(shell)
    for (key, value) in extra + tokens { out = out.replacingOccurrences(of: "[[" + key + "]]", with: value) }
    return out
}

@main struct WebStudioApp: App {
    @StateObject var store = Store()
    var body: some Scene { WindowGroup { Root().environmentObject(store) } }
}
struct Root: View {
    @AppStorage("password") var saved = "admin123"
    @State var user = ""
    @State var pass = ""
    @State var inside = false
    var body: some View {
        if inside { SiteList() } else {
            Form {
                Section("WEB STUDIO") {
                    TextField("Username", text: $user).textInputAutocapitalization(.never)
                    SecureField("Password", text: $pass)
                    Button("Sign in") { inside = user == "admin" && pass == saved }
                }
            }
        }
    }
}
struct SiteList: View {
    @EnvironmentObject var store: Store
    var body: some View {
        NavigationStack {
            List {
                ForEach($store.sites) { $s in
                    NavigationLink(s.f[s: "site_name"]) { Editor(site: $s) }
                }
                .onDelete { store.sites.remove(atOffsets: $0) }
            }
            .navigationTitle("Websites")
            .toolbar {
                NavigationLink("Settings") { SettingsView() }
            }
            .toolbar { Button("New") { store.sites.append(Site(f: ["site_name": "New site", "theme": "Blue", "currency": "UGX"])) } }
        }
    }
}
struct Editor: View {
    @Binding var site: Site
    let keys = ["site_name", "domain", "tagline", "description", "theme", "content", "phone", "whatsapp", "email", "location", "hours", "currency"]
    var templates: [String] {
        let base = ["Editorial", "Orbit 3D", "Kinetic", "Glass", "Cinematic", "Real Estate"]
        let now = site.f[s: "template"]
        return base.contains(now) ? base : base + [now]
    }
    func colour(_ n: Int) -> Binding<Color> {
        func parts() -> [String] {
            let p = site.f[s: "theme"].dropFirst(4).split(separator: ",").map(String.init)
            return site.f[s: "theme"].hasPrefix("mix:") && p.count == 3 ? p : ["#ffffff", "#111111", "#1e6fd9"]
        }
        return Binding(get: {
            let v = Int(parts()[n].dropFirst(), radix: 16) ?? 0
            return Color(red: Double((v >> 16) & 255) / 255, green: Double((v >> 8) & 255) / 255, blue: Double(v & 255) / 255)
        }, set: { new in
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            UIColor(new).getRed(&r, green: &g, blue: &b, alpha: &a)
            var p = parts()
            func c(_ x: CGFloat) -> Int { Int(max(0, min(1, x)) * 255) }
            p[n] = String(format: "#%02x%02x%02x", c(r), c(g), c(b))
            site.f[s: "theme"] = "mix:" + p.joined(separator: ",")
        })
    }
    var pageList: Binding<[Row]> {
        Binding(get: { site.pages ?? [] }, set: { site.pages = $0 })
    }
    var body: some View {
        Form {
            Picker("Template", selection: $site.f[s: "template"]) {
                ForEach(templates, id: \.self) { Text($0) }
            }
            Section("Colours") {
                ColorPicker("Background", selection: colour(0), supportsOpacity: false)
                ColorPicker("Text", selection: colour(1), supportsOpacity: false)
                ColorPicker("Accent", selection: colour(2), supportsOpacity: false)
            }
            Section("Pictures") {
                Photo(title: "Hero picture", value: $site.f[s: "hero_image"])
            }
            Section("Website") {
                ForEach(keys, id: \.self) { k in
                    TextField(k.replacingOccurrences(of: "_", with: " ").capitalized, text: $site.f[s: k], axis: .vertical)
                }
            }
            rows("Products", $site.products, "name", "category", "price")
            rows("Sections", $site.items, "title", "details", nil)
            rows("Extra pages", pageList, "title", "details", nil)
            Section {
                NavigationLink("Preview") { Web(html: page(site)) }
                ShareLink("Share website HTML", item: page(site))
            }
        }
        .navigationTitle(site.f[s: "site_name"])
    }
    func rows(_ title: String, _ list: Binding<[Row]>, _ a: String, _ b: String, _ c: String?) -> some View {
        Section(title) {
            ForEach(list.wrappedValue.indices, id: \.self) { i in
                VStack {
                    TextField(a.capitalized, text: field(list, i, a))
                    TextField(b.capitalized, text: field(list, i, b))
                    if let c = c { TextField(c.capitalized, text: field(list, i, c)) }
                    Photo(title: "Picture", value: field(list, i, "image"))
                }
            }
            .onDelete { list.wrappedValue.remove(atOffsets: $0) }
            Button("Add") { list.wrappedValue.append(["kind": "feature"]) }
        }
    }
    func field(_ list: Binding<[Row]>, _ i: Int, _ k: String) -> Binding<String> {
        Binding(get: { i < list.wrappedValue.count ? list.wrappedValue[i][s: k] : "" },
                set: { if i < list.wrappedValue.count { list.wrappedValue[i][s: k] = $0 } })
    }
}
struct Web: UIViewRepresentable {
    let html: String
    func makeUIView(context: Context) -> WKWebView { WKWebView() }
    func updateUIView(_ v: WKWebView, context: Context) { v.loadHTMLString(html, baseURL: nil) }
}

struct Photo: View {
    let title: String
    @Binding var value: String
    @State private var pick: PhotosPickerItem?
    var body: some View {
        HStack {
            PhotosPicker(value.isEmpty ? title + ": choose" : title + ": change", selection: $pick, matching: .images)
            Spacer()
            if !value.isEmpty { Button("Remove") { value = "" } }
        }
        .buttonStyle(.borderless)
        .onChange(of: pick) { item in
            Task { @MainActor in
                guard let d = try? await item?.loadTransferable(type: Data.self), let img = UIImage(data: d) else { return }
                let k = min(1, 1000 / max(img.size.width, img.size.height))
                let size = CGSize(width: img.size.width * k, height: img.size.height * k)
                let small = UIGraphicsImageRenderer(size: size).jpegData(withCompressionQuality: 0.7) { _ in
                    img.draw(in: CGRect(origin: .zero, size: size))
                }
                value = "data:image/jpeg;base64," + small.base64EncodedString()
                pick = nil
            }
        }
    }
}

struct SettingsView: View {
    @AppStorage("password") var saved = "admin123"
    @State private var old = ""
    @State private var new = ""
    @State private var note = ""
    var body: some View {
        Form {
            Section("Change password") {
                SecureField("Current password", text: $old)
                SecureField("New password", text: $new)
                Button("Save") {
                    if old == saved && new.count >= 6 { saved = new; note = "Password changed" }
                    else { note = "Check the current password. New one needs 6 or more characters." }
                }
                Text(note)
            }
        }
    }
}
