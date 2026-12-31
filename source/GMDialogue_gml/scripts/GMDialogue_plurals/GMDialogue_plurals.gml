// GMDialogue: which plural form a language uses for a number. Written by tools/gen_plurals.py: do not edit.
// Internal: nothing in this file is meant to be called by a game.
// The rules are Unicode CLDR 42's, as Yarn Spinner has them: see LICENSE-THIRD-PARTY.txt.

global.__dialogue_plural_rules = [__dialogue_plural_table([
	0, "bm bo dz hnj id ig ii in ja jbo jv jw kde kea km ko lkt lo ms my nqo osa root sah ses sg su th to tpi vi wo yo yue zh",
	1, "am as bn doi fa gu hi kn pcm zu",
	2, "ff hy kab",
	3, "ast de en et fi fy gl ia io ji lij nl sc scn sv sw ur yi",
	4, "si",
	5, "ak bho guw ln mg nso pa ti wa",
	6, "tzm",
	7, "af an asa az bal bem bez bg brx ce cgg chr ckb dv ee el eo eu fo fur gsw ha haw hu jgo jmc ka kaj kcg kk kkj kl ks ksb ku ky lb lg mas mgo ml mn mr nah nb nd ne nn nnh no nr ny nyn om or os pap ps rm rof rwk saq sd sdh seh sn so sq ss ssy st syr ta te teo tig tk tn tr ts ug uz ve vo vun wae xh xog",
	8, "da",
	9, "is",
	10, "mk",
	11, "ceb fil tl",
	12, "lv prg",
	13, "lag",
	14, "ksh",
	15, "he iw",
	16, "iu naq sat se sma smi smj smn sms",
	17, "shi",
	18, "mo ro",
	19, "bs hr sh sr",
	20, "fr",
	21, "pt",
	22, "ca it pt_PT vec",
	23, "es",
	24, "gd",
	25, "sl",
	26, "dsb hsb",
	27, "cs sk",
	28, "pl",
	29, "be",
	30, "lt",
	31, "ru uk",
	32, "br",
	33, "mt",
	34, "ga",
	35, "gv",
	36, "kw",
	37, "ar ars",
	38, "cy"
]), __dialogue_plural_table([
	39, "af am an ar ast bg bs ce cs da de dsb el es et eu fa fi fy gl gsw he hr hsb ia id in is iw ja km kn ko ky lt lv ml mn my nb nl no pa pl prg ps pt root ru sd sh si sk sl sr sw ta te th tpi tr ur uz yue zh zu",
	40, "sv",
	41, "bal fil fr ga hy lo mo ms ro tl vi",
	42, "hu",
	43, "ne",
	44, "be",
	45, "uk",
	46, "tk",
	47, "kk",
	48, "it sc scn vec",
	49, "lij",
	50, "ka",
	51, "sq",
	52, "kw",
	53, "en",
	54, "mr",
	55, "gd",
	56, "ca",
	57, "mk",
	58, "az",
	59, "gu hi",
	60, "as bn",
	61, "or",
	62, "cy"
])];

function __dialogue_plural_table(_list) {
	var _r = {}, i, j, _w;
	for (i = 0; i < array_length(_list); i += 2) {
		_w = string_split(_list[i + 1], " ");
		for (j = 0; j < array_length(_w); j++) _r[$ __DIALOGUE_KEY + _w[j]] = _list[i];
	}
	return _r;
}

/// "ZERO", "ONE", "TWO", "FEW", "MANY" or "OTHER". _language: "en", "en-US", "pt-BR"...
function __dialogue_plural(_language, _number, _ordinal) {
	var _rules = global.__dialogue_plural_rules[_ordinal ? 1 : 0], _r = _rules[$ __DIALOGUE_KEY + _language];
	if (_r == undefined) _r = _rules[$ __DIALOGUE_KEY + string_split(string_replace_all(_language, "_", "-"), "-")[0]];
	if (_r == undefined) return "OTHER";
	var n = abs(_number), i = _number < 0 ? ceil(_number) : floor(_number), f = 0, v = 0, _t = __dialogue_number_text(_number), _at = string_pos(".", _t);
	if (_at > 0 && string_pos("E", _t) == 0) {
		_t = string_delete(_t, 1, _at);
		v = string_length(_t);
		f = real(_t);
	}
	var t = f;
	switch (_r) {
		case 0:
			return "OTHER";
		case 1:
			if ((i == 0) || (n == 1)) return "ONE";
			return "OTHER";
		case 2:
			if ((i == 0) || (i == 1)) return "ONE";
			return "OTHER";
		case 3:
			if ((i == 1) && (v == 0)) return "ONE";
			return "OTHER";
		case 4:
			if (((n == 0) || (n == 1)) || ((i == 0) && (f == 1))) return "ONE";
			return "OTHER";
		case 5:
			if ((n >= 0) && (n <= 1)) return "ONE";
			return "OTHER";
		case 6:
			if (((n >= 0) && (n <= 1)) || ((n >= 11) && (n <= 99))) return "ONE";
			return "OTHER";
		case 7:
			if (n == 1) return "ONE";
			return "OTHER";
		case 8:
			if ((n == 1) || ((!(t == 0) && (i == 0)) || (i == 1))) return "ONE";
			return "OTHER";
		case 9:
			if (((t == 0) && ((i mod 10) == 1) && !((i mod 100) == 11)) || (((t mod 10) == 1) && !((t mod 100) == 11))) return "ONE";
			return "OTHER";
		case 10:
			if (((v == 0) && ((i mod 10) == 1) && !((i mod 100) == 11)) || (((f mod 10) == 1) && !((f mod 100) == 11))) return "ONE";
			return "OTHER";
		case 11:
			if ((((v == 0) && (i == 1)) || (i == 2) || (i == 3)) || ((v == 0) && !(((i mod 10) == 4) || ((i mod 10) == 6) || ((i mod 10) == 9))) || (!(v == 0) && !(((f mod 10) == 4) || ((f mod 10) == 6) || ((f mod 10) == 9)))) return "ONE";
			return "OTHER";
		case 12:
			if (((n mod 10) == 0) || (((n mod 100) >= 11) && ((n mod 100) <= 19)) || ((v == 2) && (((f mod 100) >= 11) && ((f mod 100) <= 19)))) return "ZERO";
			if ((((n mod 10) == 1) && !((n mod 100) == 11)) || ((v == 2) && ((f mod 10) == 1) && !((f mod 100) == 11)) || (!(v == 2) && ((f mod 10) == 1))) return "ONE";
			return "OTHER";
		case 13:
			if (n == 0) return "ZERO";
			if ((i == 0) || ((i == 1) && !(n == 0))) return "ONE";
			return "OTHER";
		case 14:
			if (n == 0) return "ZERO";
			if (n == 1) return "ONE";
			return "OTHER";
		case 15:
			if (((i == 1) && (v == 0)) || ((i == 0) && !(v == 0))) return "ONE";
			if ((i == 2) && (v == 0)) return "TWO";
			return "OTHER";
		case 16:
			if (n == 1) return "ONE";
			if (n == 2) return "TWO";
			return "OTHER";
		case 17:
			if ((i == 0) || (n == 1)) return "ONE";
			if ((n >= 2) && (n <= 10)) return "FEW";
			return "OTHER";
		case 18:
			if ((i == 1) && (v == 0)) return "ONE";
			if (!(v == 0) || (n == 0) || (!(n == 1) && (((n mod 100) >= 1) && ((n mod 100) <= 19)))) return "FEW";
			return "OTHER";
		case 19:
			if (((v == 0) && ((i mod 10) == 1) && !((i mod 100) == 11)) || (((f mod 10) == 1) && !((f mod 100) == 11))) return "ONE";
			if (((v == 0) && (((i mod 10) >= 2) && ((i mod 10) <= 4)) && !(((i mod 100) >= 12) && ((i mod 100) <= 14))) || ((((f mod 10) >= 2) && ((f mod 10) <= 4)) && !(((f mod 100) >= 12) && ((f mod 100) <= 14)))) return "FEW";
			return "OTHER";
		case 20:
			if ((i == 0) || (i == 1)) return "ONE";
			return "MANY";
		case 21:
			if ((i >= 0) && (i <= 1)) return "ONE";
			return "MANY";
		case 22:
			if ((i == 1) && (v == 0)) return "ONE";
			return "MANY";
		case 23:
			if (n == 1) return "ONE";
			return "MANY";
		case 24:
			if ((n == 1) || (n == 11)) return "ONE";
			if ((n == 2) || (n == 12)) return "TWO";
			if (((n >= 3) && (n <= 10)) || ((n >= 13) && (n <= 19))) return "FEW";
			return "OTHER";
		case 25:
			if ((v == 0) && ((i mod 100) == 1)) return "ONE";
			if ((v == 0) && ((i mod 100) == 2)) return "TWO";
			if (((v == 0) && (((i mod 100) >= 3) && ((i mod 100) <= 4))) || !(v == 0)) return "FEW";
			return "OTHER";
		case 26:
			if (((v == 0) && ((i mod 100) == 1)) || ((f mod 100) == 1)) return "ONE";
			if (((v == 0) && ((i mod 100) == 2)) || ((f mod 100) == 2)) return "TWO";
			if (((v == 0) && (((i mod 100) >= 3) && ((i mod 100) <= 4))) || (((f mod 100) >= 3) && ((f mod 100) <= 4))) return "FEW";
			return "OTHER";
		case 27:
			if ((i == 1) && (v == 0)) return "ONE";
			if (((i >= 2) && (i <= 4)) && (v == 0)) return "FEW";
			if (!(v == 0)) return "MANY";
			return "OTHER";
		case 28:
			if ((i == 1) && (v == 0)) return "ONE";
			if ((v == 0) && (((i mod 10) >= 2) && ((i mod 10) <= 4)) && !(((i mod 100) >= 12) && ((i mod 100) <= 14))) return "FEW";
			if (((v == 0) && !(i == 1) && (((i mod 10) >= 0) && ((i mod 10) <= 1))) || ((v == 0) && (((i mod 10) >= 5) && ((i mod 10) <= 9))) || ((v == 0) && (((i mod 100) >= 12) && ((i mod 100) <= 14)))) return "MANY";
			return "OTHER";
		case 29:
			if (((n mod 10) == 1) && !((n mod 100) == 11)) return "ONE";
			if ((((n mod 10) >= 2) && ((n mod 10) <= 4)) && !(((n mod 100) >= 12) && ((n mod 100) <= 14))) return "FEW";
			if (((n mod 10) == 0) || (((n mod 10) >= 5) && ((n mod 10) <= 9)) || (((n mod 100) >= 11) && ((n mod 100) <= 14))) return "MANY";
			return "OTHER";
		case 30:
			if (((n mod 10) == 1) && !(((n mod 100) >= 11) && ((n mod 100) <= 19))) return "ONE";
			if ((((n mod 10) >= 2) && ((n mod 10) <= 9)) && !(((n mod 100) >= 11) && ((n mod 100) <= 19))) return "FEW";
			if (!(f == 0)) return "MANY";
			return "OTHER";
		case 31:
			if ((v == 0) && ((i mod 10) == 1) && !((i mod 100) == 11)) return "ONE";
			if ((v == 0) && (((i mod 10) >= 2) && ((i mod 10) <= 4)) && !(((i mod 100) >= 12) && ((i mod 100) <= 14))) return "FEW";
			if (((v == 0) && ((i mod 10) == 0)) || ((v == 0) && (((i mod 10) >= 5) && ((i mod 10) <= 9))) || ((v == 0) && (((i mod 100) >= 11) && ((i mod 100) <= 14)))) return "MANY";
			return "OTHER";
		case 32:
			if (((n mod 10) == 1) && !(((n mod 100) == 11) || ((n mod 100) == 71) || ((n mod 100) == 91))) return "ONE";
			if (((n mod 10) == 2) && !(((n mod 100) == 12) || ((n mod 100) == 72) || ((n mod 100) == 92))) return "TWO";
			if ((((n mod 10) >= 3) && ((n mod 10) <= 4)) || (((n mod 10) == 9) && !((((n mod 100) >= 10) && ((n mod 100) <= 19)) || (((n mod 100) >= 70) && ((n mod 100) <= 79)) || (((n mod 100) >= 90) && ((n mod 100) <= 99))))) return "FEW";
			if (!(n == 0) && ((n mod 1000000) == 0)) return "MANY";
			return "OTHER";
		case 33:
			if (n == 1) return "ONE";
			if (n == 2) return "TWO";
			if ((n == 0) || (((n mod 100) >= 3) && ((n mod 100) <= 10))) return "FEW";
			if (((n mod 100) >= 11) && ((n mod 100) <= 19)) return "MANY";
			return "OTHER";
		case 34:
			if (n == 1) return "ONE";
			if (n == 2) return "TWO";
			if ((n >= 3) && (n <= 6)) return "FEW";
			if ((n >= 7) && (n <= 10)) return "MANY";
			return "OTHER";
		case 35:
			if ((v == 0) && ((i mod 10) == 1)) return "ONE";
			if ((v == 0) && ((i mod 10) == 2)) return "TWO";
			if (((v == 0) && ((i mod 100) == 0)) || ((i mod 100) == 20) || ((i mod 100) == 40) || ((i mod 100) == 60) || ((i mod 100) == 80)) return "FEW";
			if (!(v == 0)) return "MANY";
			return "OTHER";
		case 36:
			if (n == 0) return "ZERO";
			if (n == 1) return "ONE";
			if ((((n mod 100) == 2) || ((n mod 100) == 22) || ((n mod 100) == 42) || ((n mod 100) == 62) || ((n mod 100) == 82)) || ((((n mod 1000) == 0) && (((n mod 100000) >= 1000) && ((n mod 100000) <= 20000))) || ((n mod 100000) == 40000) || ((n mod 100000) == 60000) || ((n mod 100000) == 80000)) || (!(n == 0) && ((n mod 1000000) == 100000))) return "TWO";
			if (((n mod 100) == 3) || ((n mod 100) == 23) || ((n mod 100) == 43) || ((n mod 100) == 63) || ((n mod 100) == 83)) return "FEW";
			if ((!(n == 1) && ((n mod 100) == 1)) || ((n mod 100) == 21) || ((n mod 100) == 41) || ((n mod 100) == 61) || ((n mod 100) == 81)) return "MANY";
			return "OTHER";
		case 37:
			if (n == 0) return "ZERO";
			if (n == 1) return "ONE";
			if (n == 2) return "TWO";
			if (((n mod 100) >= 3) && ((n mod 100) <= 10)) return "FEW";
			if (((n mod 100) >= 11) && ((n mod 100) <= 99)) return "MANY";
			return "OTHER";
		case 38:
			if (n == 0) return "ZERO";
			if (n == 1) return "ONE";
			if (n == 2) return "TWO";
			if (n == 3) return "FEW";
			if (n == 6) return "MANY";
			return "OTHER";
		case 39:
			return "OTHER";
		case 40:
			if (((n mod 10) == 1) || (((n mod 10) == 2) && !(((n mod 100) == 11) || ((n mod 100) == 12)))) return "ONE";
			return "OTHER";
		case 41:
			if (n == 1) return "ONE";
			return "OTHER";
		case 42:
			if ((n == 1) || (n == 5)) return "ONE";
			return "OTHER";
		case 43:
			if ((n >= 1) && (n <= 4)) return "ONE";
			return "OTHER";
		case 44:
			if (((n mod 10) == 2) || (((n mod 10) == 3) && !(((n mod 100) == 12) || ((n mod 100) == 13)))) return "FEW";
			return "OTHER";
		case 45:
			if (((n mod 10) == 3) && !((n mod 100) == 13)) return "FEW";
			return "OTHER";
		case 46:
			if ((((n mod 10) == 6) || ((n mod 10) == 9)) || (n == 10)) return "FEW";
			return "OTHER";
		case 47:
			if (((n mod 10) == 6) || ((n mod 10) == 9) || (((n mod 10) == 0) && !(n == 0))) return "MANY";
			return "OTHER";
		case 48:
			if ((n == 11) || (n == 8) || (n == 80) || (n == 800)) return "MANY";
			return "OTHER";
		case 49:
			if ((n == 11) || (n == 8) || ((n >= 80) && (n <= 89)) || ((n >= 800) && (n <= 899))) return "MANY";
			return "OTHER";
		case 50:
			if (i == 1) return "ONE";
			if ((i == 0) || ((((i mod 100) >= 2) && ((i mod 100) <= 20)) || ((i mod 100) == 40) || ((i mod 100) == 60) || ((i mod 100) == 80))) return "MANY";
			return "OTHER";
		case 51:
			if (n == 1) return "ONE";
			if (((n mod 10) == 4) && !((n mod 100) == 14)) return "MANY";
			return "OTHER";
		case 52:
			if (((n >= 1) && (n <= 4)) || ((((n mod 100) >= 1) && ((n mod 100) <= 4)) || (((n mod 100) >= 21) && ((n mod 100) <= 24)) || (((n mod 100) >= 41) && ((n mod 100) <= 44)) || (((n mod 100) >= 61) && ((n mod 100) <= 64)) || (((n mod 100) >= 81) && ((n mod 100) <= 84)))) return "ONE";
			if ((n == 5) || ((n mod 100) == 5)) return "MANY";
			return "OTHER";
		case 53:
			if (((n mod 10) == 1) && !((n mod 100) == 11)) return "ONE";
			if (((n mod 10) == 2) && !((n mod 100) == 12)) return "TWO";
			if (((n mod 10) == 3) && !((n mod 100) == 13)) return "FEW";
			return "OTHER";
		case 54:
			if (n == 1) return "ONE";
			if ((n == 2) || (n == 3)) return "TWO";
			if (n == 4) return "FEW";
			return "OTHER";
		case 55:
			if ((n == 1) || (n == 11)) return "ONE";
			if ((n == 2) || (n == 12)) return "TWO";
			if ((n == 3) || (n == 13)) return "FEW";
			return "OTHER";
		case 56:
			if ((n == 1) || (n == 3)) return "ONE";
			if (n == 2) return "TWO";
			if (n == 4) return "FEW";
			return "OTHER";
		case 57:
			if (((i mod 10) == 1) && !((i mod 100) == 11)) return "ONE";
			if (((i mod 10) == 2) && !((i mod 100) == 12)) return "TWO";
			if (((i mod 10) == 7) || (((i mod 10) == 8) && !(((i mod 100) == 17) || ((i mod 100) == 18)))) return "MANY";
			return "OTHER";
		case 58:
			if ((((i mod 10) == 1) || ((i mod 10) == 2) || ((i mod 10) == 5) || ((i mod 10) == 7) || ((i mod 10) == 8)) || (((i mod 100) == 20) || ((i mod 100) == 50) || ((i mod 100) == 70) || ((i mod 100) == 80))) return "ONE";
			if ((((i mod 10) == 3) || ((i mod 10) == 4)) || (((i mod 1000) == 100) || ((i mod 1000) == 200) || ((i mod 1000) == 300) || ((i mod 1000) == 400) || ((i mod 1000) == 500) || ((i mod 1000) == 600) || ((i mod 1000) == 700) || ((i mod 1000) == 800) || ((i mod 1000) == 900))) return "FEW";
			if ((i == 0) || ((i mod 10) == 6) || (((i mod 100) == 40) || ((i mod 100) == 60) || ((i mod 100) == 90))) return "MANY";
			return "OTHER";
		case 59:
			if (n == 1) return "ONE";
			if ((n == 2) || (n == 3)) return "TWO";
			if (n == 4) return "FEW";
			if (n == 6) return "MANY";
			return "OTHER";
		case 60:
			if ((n == 1) || (n == 5) || (n == 7) || (n == 8) || (n == 9) || (n == 10)) return "ONE";
			if ((n == 2) || (n == 3)) return "TWO";
			if (n == 4) return "FEW";
			if (n == 6) return "MANY";
			return "OTHER";
		case 61:
			if ((n == 1) || (n == 5) || ((n >= 7) && (n <= 9))) return "ONE";
			if ((n == 2) || (n == 3)) return "TWO";
			if (n == 4) return "FEW";
			if (n == 6) return "MANY";
			return "OTHER";
		case 62:
			if ((n == 0) || (n == 7) || (n == 8) || (n == 9)) return "ZERO";
			if (n == 1) return "ONE";
			if (n == 2) return "TWO";
			if ((n == 3) || (n == 4)) return "FEW";
			if ((n == 5) || (n == 6)) return "MANY";
			return "OTHER";
	}
	return "OTHER";
}
