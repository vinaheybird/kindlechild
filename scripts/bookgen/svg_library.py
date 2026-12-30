"""Asset manifests (AI slugs, OpenMoji codes) and custom thick-ink SVGs for E-Ink."""

from __future__ import annotations

AI_SLUGS = [
    "boat",
    "bus",
    "cat",
    "cow",
    "dog",
    "elephant",
    "fish",
    "frog",
    "icecream",
    "jellyfish",
    "kite",
    "owl",
    "star",
    "train",
    "violin",
    "whale",
]

OPENMOJI_MAP: dict[str, list[str]] = {
    "duck": ["1F986"],
    "pig": ["1F416"],
    "sheep": ["1F411"],
    "lion": ["1F981"],
    "car": ["1F697"],
    "airplane": ["2708"],
    "firetruck": ["1F692"],
    "bicycle": ["1F6B2"],
    "rocket": ["1F680"],
    "sun": ["1F31E", "2600"],
    "apple": ["1F34E"],
    "ball": ["26BD"],
    "flower": ["1F33C"],
    "balloon": ["1F388"],
    "butterfly": ["1F98B"],
    "giraffe": ["1F992"],
    "hat": ["1F452"],
    "moon": ["1F31B", "1F319"],
    "nest": ["1FABA"],
    "umbrella": ["2602"],
    "yoyo": ["1FA80"],
    "zebra": ["1F993"],
    # Book 5: Fruits & Food
    "banana": ["1F34C"],
    "grapes": ["1F347"],
    "watermelon": ["1F349"],
    "strawberry": ["1F353"],
    "orange": ["1F34A"],
    "bread": ["1F35E"],
    "egg": ["1F95A"],
    "cake": ["1F382"],
    # Book 7: My Day at Home
    "bed": ["1F6CF"],
    "toothbrush": ["1FAA5"],
    "shirt": ["1F455"],
    "shoes": ["1F45F"],
    "spoon": ["1F944"],
    "book": ["1F4D6"],
    "teddy": ["1F9F8"],
    "bathtub": ["1F6C1"],
}

OPENMOJI_URL = "https://raw.githubusercontent.com/hfg-gmuend/openmoji/master/black/svg/{code}.svg"

NEST_FALLBACK_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g fill="none" stroke="#000000" stroke-width="14" stroke-linecap="round" stroke-linejoin="round">
    <ellipse cx="195" cy="245" rx="46" ry="62" fill="#FFFFFF"/>
    <ellipse cx="305" cy="240" rx="46" ry="62" fill="#FFFFFF"/>
    <path d="M96 280 C96 378, 416 378, 416 280 Z" fill="#FFFFFF"/>
    <ellipse cx="256" cy="280" rx="160" ry="42" fill="#FFFFFF"/>
    <path d="M120 318 C180 342, 332 342, 392 318"/>
    <path d="M148 348 C210 368, 302 368, 364 348"/>
    <path d="M108 272 L78 258 M404 272 L434 256"/>
  </g>
</svg>"""

QUILT_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g fill="none" stroke="#000000" stroke-width="14" stroke-linecap="round" stroke-linejoin="round">
    <rect x="76" y="76" width="360" height="360" rx="28" fill="#FFFFFF"/>
    <rect x="112" y="112" width="288" height="288" rx="12"/>
    <line x1="256" y1="112" x2="256" y2="400"/>
    <line x1="112" y1="256" x2="400" y2="256"/>
    <path d="M184 212 C164 192, 142 178, 142 158 C142 142, 156 132, 170 132 C178 132, 182 138, 184 144 C186 138, 190 132, 198 132 C212 132, 226 142, 226 158 C226 178, 204 192, 184 212 Z"/>
    <polygon points="328,136 339,162 366,164 345,182 352,208 328,194 304,208 311,182 290,164 317,162"/>
    <polygon points="184,280 195,306 222,308 201,326 208,352 184,338 160,352 167,326 146,308 173,306"/>
    <path d="M328 356 C308 336, 286 322, 286 302 C286 286, 300 276, 314 276 C322 276, 326 282, 328 288 C330 282, 334 276, 342 276 C356 276, 370 286, 370 302 C370 322, 348 336, 328 356 Z"/>
  </g>
</svg>"""

XYLOPHONE_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g fill="none" stroke="#000000" stroke-width="13" stroke-linecap="round" stroke-linejoin="round">
    <line x1="92" y1="168" x2="424" y2="212"/>
    <line x1="92" y1="318" x2="424" y2="274"/>
    <rect x="82" y="136" width="46" height="214" rx="18" fill="#FFFFFF"/>
    <rect x="148" y="148" width="46" height="190" rx="18" fill="#FFFFFF"/>
    <rect x="214" y="160" width="46" height="166" rx="18" fill="#FFFFFF"/>
    <rect x="280" y="172" width="46" height="142" rx="18" fill="#FFFFFF"/>
    <rect x="346" y="184" width="46" height="118" rx="18" fill="#FFFFFF"/>
    <circle cx="105" cy="166" r="5" fill="#000000"/>
    <circle cx="105" cy="320" r="5" fill="#000000"/>
    <circle cx="171" cy="176" r="5" fill="#000000"/>
    <circle cx="171" cy="310" r="5" fill="#000000"/>
    <circle cx="237" cy="186" r="5" fill="#000000"/>
    <circle cx="237" cy="300" r="5" fill="#000000"/>
    <circle cx="303" cy="196" r="5" fill="#000000"/>
    <circle cx="303" cy="290" r="5" fill="#000000"/>
    <circle cx="369" cy="206" r="5" fill="#000000"/>
    <circle cx="369" cy="280" r="5" fill="#000000"/>
    <line x1="168" y1="422" x2="218" y2="366"/>
    <circle cx="226" cy="356" r="18" fill="#FFFFFF"/>
    <line x1="354" y1="422" x2="304" y2="366"/>
    <circle cx="296" cy="356" r="18" fill="#FFFFFF"/>
  </g>
</svg>"""

TOOTHBRUSH_FALLBACK_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g fill="none" stroke="#000000" stroke-width="14" stroke-linecap="round" stroke-linejoin="round">
    <path d="M90 398 L330 158 C346 142, 370 142, 386 158 L394 166 C408 180, 408 202, 394 216 L154 456 C138 472, 110 472, 94 456 C78 440, 74 414, 90 398 Z" fill="#FFFFFF"/>
    <path d="M312 176 L262 126 C250 114, 250 96, 262 84 L298 48 C310 36, 328 36, 340 48 L390 98 Z" fill="#FFFFFF"/>
    <line x1="278" y1="108" x2="328" y2="158"/>
    <line x1="298" y1="88" x2="348" y2="138"/>
    <line x1="318" y1="68" x2="368" y2="118"/>
    <circle cx="132" cy="416" r="10" fill="#000000"/>
    <path d="M402 88 C422 72, 444 74, 456 90 C464 100, 458 118, 440 120"/>
    <circle cx="446" cy="54" r="10" fill="#FFFFFF"/>
    <circle cx="220" cy="70" r="8" fill="#FFFFFF"/>
  </g>
</svg>"""

MILK_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g fill="none" stroke="#000000" stroke-width="16" stroke-linecap="round" stroke-linejoin="round">
    <rect x="190" y="56" width="132" height="44" rx="14" fill="#FFFFFF"/>
    <path d="M204 100 L204 166 C204 198, 152 216, 152 268 L152 418 C152 440, 170 456, 192 456 L320 456 C342 456, 360 440, 360 418 L360 268 C360 216, 308 198, 308 166 L308 100 Z" fill="#FFFFFF"/>
    <path d="M156 266 C188 286, 224 246, 256 266 C288 286, 324 246, 356 266" stroke-width="13"/>
    <path d="M256 322 C256 322, 220 364, 220 388 C220 408, 236 424, 256 424 C276 424, 292 408, 292 388 C292 364, 256 322, 256 322 Z" fill="#FFFFFF" stroke-width="12"/>
  </g>
</svg>"""

CUP_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g fill="none" stroke="#000000" stroke-width="16" stroke-linecap="round" stroke-linejoin="round">
    <path d="M344 198 C418 198, 434 252, 434 286 C434 334, 396 364, 336 364" fill="none"/>
    <path d="M344 234 C384 234, 398 258, 398 284 C398 314, 378 328, 340 328" fill="none"/>
    <path d="M108 148 L352 148 L328 396 C324 428, 298 446, 266 446 L194 446 C162 446, 136 428, 132 396 Z" fill="#FFFFFF"/>
    <ellipse cx="230" cy="148" rx="122" ry="30" fill="#FFFFFF"/>
    <path d="M132 232 C164 250, 198 214, 230 232 C262 250, 296 214, 330 232" stroke-width="12"/>
    <path d="M188 308 Q230 342 272 308" stroke-width="12"/>
    <circle cx="192" cy="284" r="7" fill="#000000"/>
    <circle cx="268" cy="284" r="7" fill="#000000"/>
  </g>
</svg>"""

SHAPE_CIRCLE_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g fill="none" stroke="#000000" stroke-linecap="round" stroke-linejoin="round">
    <circle cx="256" cy="256" r="196" fill="#FFFFFF" stroke-width="20"/>
    <circle cx="256" cy="256" r="168" stroke-width="6" stroke-dasharray="16 14"/>
    <circle cx="196" cy="228" r="16" fill="#000000"/>
    <circle cx="316" cy="228" r="16" fill="#000000"/>
    <path d="M192 296 Q256 352 320 296" stroke-width="16"/>
  </g>
</svg>"""

SHAPE_SQUARE_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g fill="none" stroke="#000000" stroke-linecap="round" stroke-linejoin="round">
    <rect x="76" y="76" width="360" height="360" rx="20" fill="#FFFFFF" stroke-width="20"/>
    <rect x="108" y="108" width="296" height="296" rx="10" stroke-width="6" stroke-dasharray="16 14"/>
    <circle cx="198" cy="228" r="16" fill="#000000"/>
    <circle cx="314" cy="228" r="16" fill="#000000"/>
    <path d="M196 298 Q256 350 316 298" stroke-width="16"/>
  </g>
</svg>"""

SHAPE_TRIANGLE_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g fill="none" stroke="#000000" stroke-linecap="round" stroke-linejoin="round">
    <polygon points="256,64 452,424 60,424" fill="#FFFFFF" stroke-width="20"/>
    <polygon points="256,120 404,394 108,394" stroke-width="6" stroke-dasharray="14 14"/>
    <circle cx="212" cy="296" r="14" fill="#000000"/>
    <circle cx="300" cy="296" r="14" fill="#000000"/>
    <path d="M210 344 Q256 382 302 344" stroke-width="14"/>
  </g>
</svg>"""

SHAPE_STAR_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g fill="none" stroke="#000000" stroke-linecap="round" stroke-linejoin="round">
    <polygon points="256,48 318,176 460,196 358,296 382,438 256,372 130,438 154,296 52,196 194,176" fill="#FFFFFF" stroke-width="20"/>
    <circle cx="212" cy="244" r="14" fill="#000000"/>
    <circle cx="300" cy="244" r="14" fill="#000000"/>
    <path d="M214 294 Q256 330 298 294" stroke-width="14"/>
  </g>
</svg>"""

SHAPE_HEART_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g fill="none" stroke="#000000" stroke-linecap="round" stroke-linejoin="round">
    <path d="M256 446 C256 446, 56 320, 56 176 C56 106, 112 62, 172 62 C214 62, 244 86, 256 116 C268 86, 298 62, 340 62 C400 62, 456 106, 456 176 C456 320, 256 446, 256 446 Z" fill="#FFFFFF" stroke-width="20"/>
    <circle cx="196" cy="216" r="15" fill="#000000"/>
    <circle cx="316" cy="216" r="15" fill="#000000"/>
    <path d="M204 282 Q256 328 308 282" stroke-width="15"/>
  </g>
</svg>"""

SHAPE_RECTANGLE_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">
  <g fill="none" stroke="#000000" stroke-linecap="round" stroke-linejoin="round">
    <rect x="44" y="128" width="424" height="256" rx="20" fill="#FFFFFF" stroke-width="20"/>
    <rect x="76" y="160" width="360" height="192" rx="10" stroke-width="6" stroke-dasharray="16 14"/>
    <circle cx="192" cy="242" r="15" fill="#000000"/>
    <circle cx="320" cy="242" r="15" fill="#000000"/>
    <path d="M200 302 Q256 342 312 302" stroke-width="15"/>
  </g>
</svg>"""

OPP_BIG_SMALL_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 420">
  <g fill="none" stroke="#000000" stroke-linecap="round" stroke-linejoin="round">
    <line x1="340" y1="36" x2="340" y2="384" stroke-width="6" stroke-dasharray="14 14"/>
    <line x1="36" y1="362" x2="564" y2="362" stroke-width="10"/>
    <circle cx="182" cy="216" r="138" fill="#FFFFFF" stroke-width="18"/>
    <path d="M62 152 Q182 216 302 152" stroke-width="10"/>
    <path d="M62 280 Q182 216 302 280" stroke-width="10"/>
    <line x1="182" y1="78" x2="182" y2="354" stroke-width="10"/>
    <circle cx="468" cy="310" r="46" fill="#FFFFFF" stroke-width="14"/>
    <path d="M428 288 Q468 310 508 288" stroke-width="7"/>
    <path d="M428 332 Q468 310 508 332" stroke-width="7"/>
    <line x1="468" y1="264" x2="468" y2="356" stroke-width="7"/>
  </g>
</svg>"""

OPP_DAY_NIGHT_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 420">
  <g fill="none" stroke="#000000" stroke-linecap="round" stroke-linejoin="round">
    <line x1="300" y1="36" x2="300" y2="384" stroke-width="6" stroke-dasharray="14 14"/>
    <circle cx="150" cy="210" r="68" fill="#FFFFFF" stroke-width="16"/>
    <line x1="150" y1="74" x2="150" y2="112" stroke-width="16"/>
    <line x1="150" y1="308" x2="150" y2="346" stroke-width="16"/>
    <line x1="14" y1="210" x2="52" y2="210" stroke-width="16"/>
    <line x1="248" y1="210" x2="286" y2="210" stroke-width="16"/>
    <line x1="54" y1="114" x2="82" y2="142" stroke-width="16"/>
    <line x1="218" y1="278" x2="246" y2="306" stroke-width="16"/>
    <line x1="246" y1="114" x2="218" y2="142" stroke-width="16"/>
    <line x1="82" y1="278" x2="54" y2="306" stroke-width="16"/>
    <circle cx="128" cy="196" r="8" fill="#000000"/>
    <circle cx="172" cy="196" r="8" fill="#000000"/>
    <path d="M126 228 Q150 248 174 228" stroke-width="10"/>
    <path d="M466 104 C394 104, 344 162, 344 228 C344 298, 400 344, 468 344 C498 344, 524 334, 542 316 C498 326, 450 306, 428 266 C406 226, 412 170, 444 134 C452 124, 460 112, 466 104 Z" fill="#FFFFFF" stroke-width="16"/>
    <polygon points="518,92 526,114 548,116 532,130 536,152 518,140 500,152 504,130 488,116 510,114" fill="#FFFFFF" stroke-width="10"/>
    <polygon points="536,204 542,220 558,222 546,232 549,248 536,239 523,248 526,232 514,222 530,220" fill="#FFFFFF" stroke-width="8"/>
    <circle cx="484" cy="186" r="8" fill="#000000"/>
  </g>
</svg>"""

OPP_UP_DOWN_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 420">
  <g fill="none" stroke="#000000" stroke-linecap="round" stroke-linejoin="round">
    <line x1="300" y1="36" x2="300" y2="384" stroke-width="6" stroke-dasharray="14 14"/>
    <polygon points="150,58 242,172 186,172 186,348 114,348 114,172 58,172" fill="#FFFFFF" stroke-width="16"/>
    <line x1="76" y1="378" x2="224" y2="378" stroke-width="8" stroke-dasharray="12 10"/>
    <polygon points="450,362 542,248 486,248 486,72 414,72 414,248 358,248" fill="#FFFFFF" stroke-width="16"/>
    <line x1="376" y1="378" x2="524" y2="378" stroke-width="14"/>
  </g>
</svg>"""

OPP_HAPPY_SLEEPY_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 420">
  <g fill="none" stroke="#000000" stroke-linecap="round" stroke-linejoin="round">
    <line x1="300" y1="36" x2="300" y2="384" stroke-width="6" stroke-dasharray="14 14"/>
    <circle cx="150" cy="218" r="118" fill="#FFFFFF" stroke-width="16"/>
    <circle cx="108" cy="190" r="14" fill="#000000"/>
    <circle cx="192" cy="190" r="14" fill="#000000"/>
    <path d="M98 244 Q150 308 202 244" stroke-width="16"/>
    <circle cx="446" cy="224" r="114" fill="#FFFFFF" stroke-width="16"/>
    <path d="M388 204 Q408 224 428 204" stroke-width="14"/>
    <path d="M464 204 Q484 224 504 204" stroke-width="14"/>
    <path d="M424 270 Q446 284 468 270" stroke-width="12"/>
    <path d="M498 86 L530 86 L498 118 L530 118" stroke-width="10"/>
    <path d="M542 54 L566 54 L542 78 L566 78" stroke-width="8"/>
  </g>
</svg>"""

CUSTOM_SVGS: dict[str, tuple[str, int, int]] = {
    "quilt": (QUILT_SVG, 1024, 1024),
    "xylophone": (XYLOPHONE_SVG, 1024, 1024),
    "milk": (MILK_SVG, 1024, 1024),
    "cup": (CUP_SVG, 1024, 1024),
    "shape_circle": (SHAPE_CIRCLE_SVG, 1024, 1024),
    "shape_square": (SHAPE_SQUARE_SVG, 1024, 1024),
    "shape_triangle": (SHAPE_TRIANGLE_SVG, 1024, 1024),
    "shape_star": (SHAPE_STAR_SVG, 1024, 1024),
    "shape_heart": (SHAPE_HEART_SVG, 1024, 1024),
    "shape_rectangle": (SHAPE_RECTANGLE_SVG, 1024, 1024),
    "opp_big_small": (OPP_BIG_SMALL_SVG, 1200, 840),
    "opp_day_night": (OPP_DAY_NIGHT_SVG, 1200, 840),
    "opp_up_down": (OPP_UP_DOWN_SVG, 1200, 840),
    "opp_happy_sleepy": (OPP_HAPPY_SLEEPY_SVG, 1200, 840),
}

SLEEP_RAW_SVG = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 800">
  <g fill="none" stroke="#000000" stroke-width="12" stroke-linecap="round" stroke-linejoin="round">
    <polygon points="118,118 130,148 162,150 137,170 145,200 118,184 91,200 99,170 74,150 106,148" fill="#FFFFFF"/>
    <polygon points="484,148 493,170 516,172 498,186 504,208 484,196 464,208 470,186 452,172 475,170" fill="#FFFFFF"/>
    <polygon points="132,575 140,594 160,596 144,608 149,628 132,618 115,628 120,608 104,596 124,594" fill="#FFFFFF"/>
    <circle cx="210" cy="110" r="6" fill="#000000"/>
    <circle cx="440" cy="270" r="6" fill="#000000"/>
    <circle cx="485" cy="545" r="7" fill="#000000"/>
    <path d="M350 185 C210 185, 115 305, 115 445 C115 595, 225 690, 380 690 C442 690, 494 668, 528 632 C448 656, 355 628, 305 562 C252 492, 254 378, 315 294 C346 250, 388 220, 434 206 C408 192, 380 185, 350 185 Z" fill="#FFFFFF"/>
    <circle cx="315" cy="340" r="28" fill="#FFFFFF"/>
    <circle cx="425" cy="340" r="28" fill="#FFFFFF"/>
    <circle cx="315" cy="340" r="12"/>
    <circle cx="425" cy="340" r="12"/>
    <path d="M292 475 C270 535, 302 592, 372 592 C438 592, 468 538, 446 475 Z" fill="#FFFFFF"/>
    <ellipse cx="370" cy="402" rx="74" ry="66" fill="#FFFFFF"/>
    <ellipse cx="370" cy="426" rx="30" ry="22" fill="#FFFFFF"/>
    <ellipse cx="370" cy="416" rx="9" ry="6" fill="#000000"/>
    <path d="M357 432 Q370 442 383 432" stroke-width="8"/>
    <path d="M324 390 Q338 402 352 390"/>
    <path d="M388 390 Q402 402 416 390"/>
    <ellipse cx="312" cy="505" rx="24" ry="18" fill="#FFFFFF"/>
    <ellipse cx="426" cy="505" rx="24" ry="18" fill="#FFFFFF"/>
    <path d="M332 346 C348 292, 412 276, 460 304 C432 318, 418 334, 416 352 Z" fill="#FFFFFF"/>
    <circle cx="468" cy="308" r="14" fill="#FFFFFF"/>
    <path d="M446 376 L474 376 L446 406 L474 406"/>
    <path d="M482 344 L504 344 L482 368 L504 368"/>
  </g>
</svg>"""
