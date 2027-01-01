extends RefCounted
## Every icon in the game, drawn as white shapes on a 64 x 64 grid. The HUD and
## menus tint them; pickups in the yard wear them on a colored badge.

const LINE := 'fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"'
const THIN := 'fill="none" stroke="#fff" stroke-width="3.5" stroke-linecap="round" stroke-linejoin="round"'

# The four stats, in the order the HUD shows them.
const STATS := {
	"cap": {"name": "Power", "color": Color(1.0, 0.32, 0.25), "max": 0.6},
	"dew": {"name": "Cooldown", "color": Color(1.0, 0.72, 0.15), "max": 0.3},
	"heart": {"name": "Health", "color": Color(0.35, 0.88, 0.42), "max": 0.5},
	"wing": {"name": "Speed", "color": Color(0.3, 0.75, 1.0), "max": 0.3},
}

const ART := {
	# --- stats: crossed swords, hourglass, heart, winged foot-speed ---
	"stat_cap": '<g transform="rotate(-45 32 32)"><path d="M32 -6 L38 3 V38 H47 V45 H36 V56 H39 V62 H25 V56 H28 V45 H17 V38 H26 V3 Z"/></g><g transform="rotate(45 32 32)"><path d="M32 -6 L38 3 V38 H47 V45 H36 V56 H39 V62 H25 V56 H28 V45 H17 V38 H26 V3 Z" stroke="#000" stroke-opacity="0.5" stroke-width="3"/></g>',
	"stat_dew": '<path d="M14 6 H50 V13 H46 C46 24 39 28 36 32 C39 36 46 40 46 51 H50 V58 H14 V51 H18 C18 40 25 36 28 32 C25 28 18 24 18 13 H14 Z"/><path d="M24 16 H40 C39 22 35 25 32 28 C29 25 25 22 24 16 Z" fill="#000" fill-opacity="0.45"/>',
	"stat_heart": '<path d="M32 56 C10 40 5 29 7 20 C10 7 26 6 32 18 C38 6 54 7 57 20 C59 29 54 40 32 56 Z"/><path d="M29 22 H35 V29 H42 V35 H35 V42 H29 V35 H22 V29 H29 Z" fill="#000" fill-opacity="0.45"/>',
	"stat_wing": '<path d="M6 46 C8 22 28 8 58 8 C56 15 52 19 46 21 C50 22 52 22 53 22 C50 30 44 33 38 33 C41 35 43 35 44 35 C39 44 27 47 18 45 L12 56 L6 54 Z"/>',
	# --- power-ups ---
	"nectar": '<path d="M32 5 C44 22 51 31 51 41 A19 19 0 0 1 13 41 C13 31 20 22 32 5 Z"/><path d="M29 31 H35 V38 H42 V44 H35 V51 H29 V44 H22 V38 H29 Z" fill="#000" fill-opacity="0.45"/>',
	"cap": '<path d="M32 5 L56 13 V31 C56 45 45 54 32 60 C19 54 8 45 8 31 V13 Z"/><path d="M32 14 L47 19 V31 C47 40 40 46 32 50 Z" fill="#000" fill-opacity="0.35"/>',
	"sugar": '<path d="M37 4 L12 36 H28 L23 60 L52 25 H35 Z"/>',
	# --- charms ---
	"ember": '<path d="M44 12 C58 18 60 44 30 58 C18 63 8 58 5 52 C22 52 28 40 30 26 C32 17 38 12 44 12 Z"/><path d="M42 13 C40 6 46 2 54 3" %LINE%/>',
	"frost": '<g %LINE%><path d="M32 4 V60 M8 18 L56 46 M56 18 L8 46 M24 9 L32 17 L40 9 M24 55 L32 47 L40 55"/></g>',
	"echo": '<path d="M8 50 C6 26 20 8 36 10 C52 12 60 26 56 40 C53 52 40 56 32 50 C24 44 28 32 36 32 C42 32 44 38 40 42" %LINE%/>',
	"lens": '<g %LINE%><circle cx="26" cy="26" r="18"/><path d="M40 40 L58 58"/></g><path d="M16 26 A10 10 0 0 1 26 16" %THIN%/>',
	"amber": '<path d="M32 4 L54 20 L50 48 L32 60 L14 48 L10 20 Z"/><path d="M32 18 V44 M24 24 L40 38 M40 24 L24 38" stroke="#000" stroke-opacity="0.5" stroke-width="4"/>',
	"seed": '<path d="M32 2 L46 16 H38 V24 H26 V16 H18 Z"/><path d="M16 30 H48 M48 38 H16 M16 46 H48" %LINE%/><path d="M12 53 H52 V60 H12 Z"/>',
	"thorn": '<path d="M32 2 L38 20 L54 10 L46 26 L62 32 L46 38 L54 54 L38 44 L32 62 L26 44 L10 54 L18 38 L2 32 L18 26 L10 10 L26 20 Z"/>',
	"fang": '<path d="M8 8 H28 C28 28 24 44 16 56 C10 40 7 24 8 8 Z M36 8 H56 C57 24 54 40 48 56 C40 44 36 28 36 8 Z"/>',
	"stone": '<path d="M8 6 H24 V34 C24 46 40 46 40 34 V6 H56 V34 C56 66 8 66 8 34 Z"/><path d="M8 16 H24 M40 16 H56" stroke="#000" stroke-opacity="0.5" stroke-width="5"/>',
	"fuzz": '<path d="M32 2 L36 14 L46 6 L45 19 L58 16 L50 27 L62 32 L50 37 L58 48 L45 45 L46 58 L36 50 L32 62 L28 50 L18 58 L19 45 L6 48 L14 37 L2 32 L14 27 L6 16 L19 19 L18 6 L28 14 Z"/><path d="M36 18 L24 34 H32 L28 46 L42 29 H34 Z" fill="#000" fill-opacity="0.5"/>',
	# --- legendary weapons ---
	"sunlance": '<path d="M60 4 L52 28 L36 12 Z"/><path d="M40 24 L10 54" %LINE%/><path d="M14 38 L26 50 L20 56 L8 44 Z"/>',
	"maul": '<path d="M26 6 L58 38 L46 50 L14 18 Z"/><path d="M28 36 L6 58" %LINE%/><path d="M52 4 L44 14 H52 L46 24" %THIN%/>',
	# --- tanks ---
	"charge": '<path d="M5 20 H22 V28 H5 Z M1 34 H18 V42 H1 Z"/><path d="M24 50 C40 50 46 40 44 26 C43 18 47 11 58 7 C55 16 57 23 58 31 C60 48 46 60 24 58 Z"/>',
	"guard": '<path d="M32 5 L56 13 V31 C56 45 45 54 32 60 C19 54 8 45 8 31 V13 Z M32 13 L16 18 V31 C16 40 23 46 32 51 C41 46 48 40 48 31 V18 Z" fill-rule="evenodd"/><path d="M32 21 L41 24 V32 C41 37 37 40 32 43 C27 40 23 37 23 32 V24 Z"/>',
	"stampede": '<path d="M4 44 L20 12 L28 28 L36 8 L44 28 L54 14 L60 44 Z"/><path d="M4 50 H60 V57 H4 Z"/>',
	"slam": '<path d="M24 4 H40 V22 H52 L32 42 L12 22 H24 Z"/><path d="M4 48 L18 44 L24 52 L32 46 L40 52 L46 44 L60 48 L54 60 H10 Z"/>',
	"bulwark": '<path d="M5 12 H23 V26 H5 Z M27 12 H59 V26 H27 Z M5 30 H37 V44 H5 Z M41 30 H59 V44 H41 Z M5 48 H23 V58 H5 Z M27 48 H59 V58 H27 Z"/>',
	"stance": '<circle cx="32" cy="32" r="9"/><g %LINE%><circle cx="32" cy="32" r="20"/><path d="M32 4 V16 M32 48 V60 M4 32 H16 M48 32 H60"/></g>',
	"roll": '<g %LINE%><path d="M54 32 A22 22 0 1 1 42 12"/><path d="M42 32 A10 10 0 1 1 34 22"/></g><path d="M36 3 L56 11 L40 24 Z"/>',
	"ball": '<path d="M32 5 A27 27 0 1 0 32 59 A27 27 0 1 0 32 5 Z M14 30 C22 24 42 24 50 30 L50 36 C42 30 22 30 14 36 Z M19 17 C26 13 38 13 45 17 L47 22 C38 18 26 18 17 22 Z M17 43 C25 38 39 38 47 43 L44 48 C37 44 27 44 20 48 Z" fill-rule="evenodd"/>',
	# --- front liners ---
	"grab": '<path d="M28 58 C10 52 4 38 8 24 C10 15 17 8 26 5 C20 14 19 22 22 28 L28 24 L26 34 C25 42 28 50 28 58 Z"/><path d="M36 58 C54 52 60 38 56 24 C54 15 47 8 38 5 C44 14 45 22 42 28 L36 24 L38 34 C39 42 36 50 36 58 Z"/>',
	"fling": '<circle cx="46" cy="18" r="13"/><g %LINE%><path d="M6 58 C10 42 18 34 28 30"/><path d="M20 60 C23 50 29 43 37 39"/><path d="M4 42 C7 34 12 28 20 23"/></g>',
	"titan": '<path d="M20 6 L42 4 L54 16 L50 32 L32 38 L14 30 L11 16 Z"/><path d="M8 40 L16 38 L20 48 L32 46 L44 48 L48 38 L56 40 L50 58 H14 Z"/>',
	"slash": '<path d="M8 6 C34 10 52 28 56 58 C42 34 28 20 8 6 Z"/><path d="M4 24 C22 28 36 40 40 60 C28 42 18 32 4 24 Z"/><path d="M28 3 C44 6 56 18 61 34 C51 20 42 12 28 3 Z"/>',
	"counter": '<path d="M50 4 L60 14 L32 42 L22 32 Z"/><path d="M17 31 L33 47 L28 52 L12 36 Z"/><path d="M14 44 L20 50 L10 60 L4 54 Z"/><path d="M10 6 L14 16 L24 20 L14 24 L10 34 L6 24 L-4 20 L6 16 Z"/>',
	"flurry": '<path d="M4 12 C24 14 46 26 60 46 C40 32 22 22 4 12 Z M4 28 C20 30 38 40 50 58 C34 44 20 36 4 28 Z M18 3 C36 6 52 16 61 30 C46 18 34 10 18 3 Z M60 4 C50 24 34 44 8 60 C28 40 42 24 60 4 Z"/>',
	"rush": '<path d="M62 32 L30 20 V28 H20 V36 H30 V44 Z"/><path d="M4 18 H20 V23 H4 Z M0 30 H14 V35 H0 Z M4 42 H20 V47 H4 Z"/>',
	"frenzy": '<path d="M34 3 C36 16 52 22 52 40 C52 52 43 61 32 61 C20 61 12 52 12 41 C12 31 18 26 20 18 C25 22 27 26 27 30 C33 24 36 14 34 3 Z"/><path d="M32 34 C34 41 41 43 41 50 C41 55 37 58 32 58 C27 58 23 55 23 50 C23 44 29 41 32 34 Z" fill="#000" fill-opacity="0.45"/>',
	"warbuzz": '<path d="M32 52 C16 41 12 33 14 26 C16 17 28 16 32 25 C36 16 48 17 50 26 C52 33 48 41 32 52 Z"/><g %LINE%><path d="M6 14 C1 26 1 40 6 50 M58 14 C63 26 63 40 58 50"/></g>',
	# --- healers ---
	"healshot": '<path d="M40 4 C50 18 56 25 56 33 A16 16 0 0 1 24 33 C24 25 30 18 40 4 Z"/><path d="M37 24 H43 V31 H50 V37 H43 V44 H37 V37 H30 V31 H37 Z" fill="#000" fill-opacity="0.45"/><g %LINE%><path d="M6 58 L16 48 M5 42 L12 36 M22 60 L28 54"/></g>',
	"cone": '<path d="M4 32 L14 24 V40 Z"/><circle cx="25" cy="32" r="5"/><circle cx="38" cy="22" r="6"/><circle cx="38" cy="42" r="6"/><circle cx="54" cy="11" r="7"/><circle cx="55" cy="32" r="7"/><circle cx="54" cy="53" r="7"/>',
	"lucky": '<path d="M31 30 C14 32 6 24 9 15 C12 8 20 8 23 13 C25 4 34 3 37 10 C40 18 36 25 31 30 Z"/><path d="M34 31 C38 14 48 8 55 13 C61 18 58 26 53 27 C61 31 60 40 53 42 C45 43 39 37 34 31 Z"/><path d="M29 33 C28 50 20 56 12 52 C6 47 8 40 13 38 C5 36 6 27 13 25 C20 24 25 28 29 33 Z"/><path d="M33 36 C36 46 42 54 52 60 L47 63 C38 58 32 48 30 37 Z"/>',
	"honey": '<path d="M16 4 L30 4 L37 16 L30 28 H16 L9 16 Z M41 18 H53 L60 30 L53 42 H41 L34 30 Z M16 32 H30 L37 44 L30 56 H16 L9 44 Z"/><path d="M48 46 C52 52 54 54 54 57 A6 6 0 0 1 42 57 C42 54 44 52 48 46 Z"/>',
	"jab": '<path d="M60 4 L44 34 L30 20 Z"/><path d="M26 23 L41 38 L34 45 L19 30 Z"/><path d="M16 34 L30 48 L22 54 L10 42 Z"/><path d="M8 47 L17 56 L10 61 L3 54 Z"/>',
	"swarm": '<g transform="translate(14 -4) scale(0.75)"><ellipse cx="32" cy="36" rx="20" ry="13"/><path d="M52 36 L62 38 L51 41 Z"/><ellipse cx="27" cy="16" rx="7" ry="12" transform="rotate(-25 27 16)"/><ellipse cx="41" cy="17" rx="7" ry="11" transform="rotate(25 41 17)"/><path d="M26 24 H31 V48 H26 Z M37 24 H42 V48 H37 Z" fill="#000" fill-opacity="0.5"/></g><g transform="translate(-4 30) scale(0.5)"><ellipse cx="32" cy="36" rx="20" ry="13"/><path d="M52 36 L62 38 L51 41 Z"/><ellipse cx="27" cy="16" rx="7" ry="12" transform="rotate(-25 27 16)"/><ellipse cx="41" cy="17" rx="7" ry="11" transform="rotate(25 41 17)"/><path d="M26 24 H31 V48 H26 Z M37 24 H42 V48 H37 Z" fill="#000" fill-opacity="0.5"/></g><g transform="translate(30 36) scale(0.45)"><ellipse cx="32" cy="36" rx="20" ry="13"/><path d="M52 36 L62 38 L51 41 Z"/><ellipse cx="27" cy="16" rx="7" ry="12" transform="rotate(-25 27 16)"/><ellipse cx="41" cy="17" rx="7" ry="11" transform="rotate(25 41 17)"/><path d="M26 24 H31 V48 H26 Z M37 24 H42 V48 H37 Z" fill="#000" fill-opacity="0.5"/></g>',
	"cloud": '<path d="M16 46 A12 12 0 0 1 15 22 A17 17 0 0 1 47 19 A14 14 0 0 1 48 46 Z"/><circle cx="18" cy="55" r="4"/><circle cx="33" cy="57" r="4"/><circle cx="48" cy="55" r="4"/>',
	"gust": '<g %LINE%><path d="M4 24 H38 A9 9 0 1 0 29 14"/><path d="M4 36 H50 A9 9 0 1 1 42 47"/><path d="M4 48 H26 A6 6 0 1 1 20 55"/></g>',
	"veil": '<path d="M42 6 A27 27 0 1 0 58 42 A22 22 0 0 1 42 6 Z"/><path d="M50 12 L53 20 L61 23 L53 26 L50 34 L47 26 L39 23 L47 20 Z"/>',
	# --- support ---
	"mark": '<g %LINE%><path d="M4 20 V6 H18 M46 6 H60 V20 M60 44 V58 H46 M18 58 H4 V44"/></g><circle cx="32" cy="32" r="12"/>',
	"trail": '<circle cx="50" cy="16" r="11"/><circle cx="33" cy="32" r="7"/><circle cx="20" cy="43" r="5"/><circle cx="10" cy="52" r="4"/><path d="M6 20 H28 V25 H6 Z M2 31 H18 V36 H2 Z"/>',
	"nova": '<path d="M32 2 L37 20 L53 11 L44 27 L62 32 L44 37 L53 53 L37 44 L32 62 L27 44 L11 53 L20 37 L2 32 L20 27 L11 11 L27 20 Z"/>',
	"silk": '<circle cx="13" cy="51" r="9"/><g %LINE%><path d="M20 44 C26 30 34 42 40 28"/></g><path d="M58 4 L55 30 L34 14 Z"/>',
	"sticky": '<path d="M32 8 C40 8 40 16 46 17 C55 18 58 26 53 32 C49 38 55 43 51 50 C46 57 39 51 33 54 C25 59 15 57 14 48 C14 41 6 39 7 30 C8 22 17 24 20 17 C22 11 26 8 32 8 Z"/><circle cx="57" cy="10" r="5"/><circle cx="8" cy="12" r="4"/>',
	"web": '<g %THIN%><path d="M32 3 V61 M3 32 H61 M11 11 L53 53 M53 11 L11 53"/><path d="M32 20 L41 23 L44 32 L41 41 L32 44 L23 41 L20 32 L23 23 Z"/><path d="M32 8 L49 15 L56 32 L49 49 L32 56 L15 49 L8 32 L15 15 Z"/></g>',
	"eagle": '<path d="M2 32 C14 12 50 12 62 32 C50 52 14 52 2 32 Z M32 18 A14 14 0 1 0 32 46 A14 14 0 1 0 32 18 Z" fill-rule="evenodd"/><circle cx="32" cy="32" r="8"/>',
	"airlift": '<path d="M32 3 L48 21 H39 V38 H25 V21 H16 Z"/><path d="M3 30 C12 30 19 36 21 46 C12 47 5 41 3 30 Z M61 30 C52 30 45 36 43 46 C52 47 59 41 61 30 Z"/><circle cx="32" cy="52" r="9"/>',
	"whirl": '<path d="M6 6 H58 L52 15 H12 Z M15 19 H50 L45 28 H20 Z M22 32 H46 L40 41 H25 Z M27 45 H40 L34 61 Z"/>',
	"boost": '<path d="M32 4 L58 28 V42 L32 18 L6 42 V28 Z M32 26 L58 50 V62 L32 39 L6 62 V50 Z"/>',
	# --- shared moves ---
	"pebble": '<path d="M26 20 L46 14 L60 28 L56 46 L36 52 L20 40 Z"/><path d="M3 20 H18 V25 H3 Z M0 32 H13 V37 H0 Z M3 44 H18 V49 H3 Z"/>',
	"wind": '<path d="M22 4 H42 V22 H60 V42 H42 V60 H22 V42 H4 V22 H22 Z"/>',
	"legs": '<path d="M6 8 L26 32 L6 56 H20 L40 32 L20 8 Z M30 8 L50 32 L30 56 H42 L62 32 L42 8 Z"/>',
}

static var _made := {}


static func _svg(body: String, width := 64) -> ImageTexture:
	var source := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d">%s</svg>' % [width, width, width, width, body]
	var image := Image.new()
	if image.load_svg_from_string(source, 3.0) != OK:
		push_error("An icon could not be drawn")
		return null
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func _art(id: String) -> String:
	return '<g fill="#fff">%s</g>' % ART[id].replace("%LINE%", LINE).replace("%THIN%", THIN)


## A plain white icon: an ability's `kind`, a power-up, or "stat_" and a stat.
static func icon(id: String) -> ImageTexture:
	if not _made.has(id):
		_made[id] = _svg(_art(id))
	return _made[id]


## The icon on a colored, dark-rimmed badge, for pickups.
static func badge(id: String, color: Color) -> ImageTexture:
	var key := "badge_" + id
	if not _made.has(key):
		_made[key] = _svg('<path d="M48 4 L88 26 V70 L48 92 L8 70 V26 Z" fill="#%s" stroke="#14181f" stroke-width="7" stroke-linejoin="round"/><g transform="translate(20 20) scale(0.875)">%s</g>' % [color.darkened(0.12).to_html(false), _art(id)], 96)
	return _made[key]


## A picture box for menus.
static func picture(parent: Node, texture: Texture2D, size: float, color := Color.WHITE) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.custom_minimum_size = Vector2(size, size)
	rect.modulate = color
	parent.add_child(rect)
	return rect
