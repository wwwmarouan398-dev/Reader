extends RefCounted

static func load_book_from_file(path: String) -> Dictionary:
	var ext = path.get_extension().to_lower()
	if ext == "epub":
		return _parse_epub(path)
	elif ext == "txt" or ext == "md":
		return _parse_plain_text(path)
	elif ext == "html" or ext == "htm" or ext == "xhtml":
		var raw = FileAccess.get_file_as_string(path)
		if raw.is_empty():
			return {"error": "Could not read HTML file."}
		var blocks = _html_to_blocks(raw)
		if blocks.is_empty():
			return {"error": "No readable text found in HTML file."}
		return {"title": path.get_file().get_basename(), "author": "", "chapters": [{"title": path.get_file().get_basename(), "blocks": blocks}]}
	elif ext == "json":
		var jtxt = FileAccess.get_file_as_string(path)
		var parsed = JSON.parse_string(jtxt)
		if parsed is Array:
			return {"title": path.get_file().get_basename(), "author": "", "chapters": parsed}
		elif parsed is Dictionary and parsed.has("chapters"):
			return parsed
	return {"error": "Unsupported format. Choose .epub, .txt, .md, or .html"}

static func _parse_epub(path: String) -> Dictionary:
	var zr = ZIPReader.new()
	var err = zr.open(path)
	if err != OK:
		return {"error": "Failed to open EPUB archive (code " + str(err) + "). Check storage permission."}

	var files = zr.get_files()
	var files_map = {}
	for f in files:
		files_map[f.to_lower()] = f

	var opf_path = ""
	if files_map.has("meta-inf/container.xml"):
		var cont_xml = zr.read_file(files_map["meta-inf/container.xml"]).get_string_from_utf8()
		var re_root = RegEx.new()
		re_root.compile("full-path\\s*=\\s*[\"']([^\"']+)[\"']")
		var m = re_root.search(cont_xml)
		if m != null:
			opf_path = m.get_string(1).uri_decode()

	var title = path.get_file().get_basename()
	var author = ""
	var ordered_paths: Array = []

	if not opf_path.is_empty() and files_map.has(opf_path.to_lower()):
		var real_opf = files_map[opf_path.to_lower()]
		var opf_xml = zr.read_file(real_opf).get_string_from_utf8()
		var base_dir = real_opf.get_base_dir()

		var re_title = RegEx.new()
		re_title.compile("<(?:dc:)?title[^>]*>([\\s\\S]*?)</(?:dc:)?title>")
		var mt = re_title.search(opf_xml)
		if mt != null:
			var t_clean = _decode_entities(_strip_tags(mt.get_string(1))).strip_edges()
			if not t_clean.is_empty():
				title = t_clean

		var re_author = RegEx.new()
		re_author.compile("<(?:dc:)?creator[^>]*>([\\s\\S]*?)</(?:dc:)?creator>")
		var ma = re_author.search(opf_xml)
		if ma != null:
			author = _decode_entities(_strip_tags(ma.get_string(1))).strip_edges()

		var manifest = {}
		var re_item = RegEx.new()
		re_item.compile("<item\\s+([^>]+)/?>")
		var re_id = RegEx.new()
		re_id.compile("\\bid\\s*=\\s*[\"']([^\"']+)[\"']")
		var re_href = RegEx.new()
		re_href.compile("\\bhref\\s*=\\s*[\"']([^\"']+)[\"']")
		var re_mtype = RegEx.new()
		re_mtype.compile("media-type\\s*=\\s*[\"']([^\"']+)[\"']")

		for match_item in re_item.search_all(opf_xml):
			var attrs = match_item.get_string(1)
			var mid = re_id.search(attrs)
			var mhref = re_href.search(attrs)
			if mid != null and mhref != null:
				var mtype = re_mtype.search(attrs)
				var mt_str = mtype.get_string(1).to_lower() if mtype != null else ""
				var href_str = mhref.get_string(1).uri_decode().split("#")[0]
				var hext = href_str.get_extension().to_lower()
				if mt_str.find("html") != -1 or mt_str.find("xml") != -1 or hext in ["xhtml", "html", "htm", "xml"]:
					var full = _normalize_zip_path(base_dir, href_str)
					if files_map.has(full.to_lower()):
						manifest[mid.get_string(1)] = files_map[full.to_lower()]

		var re_spine = RegEx.new()
		re_spine.compile("<itemref\\s+[^>]*idref\\s*=\\s*[\"']([^\"']+)[\"']")
		for sm in re_spine.search_all(opf_xml):
			var sid = sm.get_string(1)
			if manifest.has(sid):
				var entry = manifest[sid]
				if not (entry in ordered_paths):
					ordered_paths.append(entry)

	if ordered_paths.is_empty():
		var sorted_files = Array(files)
		sorted_files.sort()
		for f in sorted_files:
			var fext = f.get_extension().to_lower()
			if fext in ["xhtml", "html", "htm"]:
				ordered_paths.append(f)

	var chapters: Array = []
	var ch_num = 1
	for fpath in ordered_paths:
		var raw_bytes = zr.read_file(fpath)
		var html = raw_bytes.get_string_from_utf8()
		var ch_title = _extract_heading(html)
		var blocks = _html_to_blocks(html)
		if blocks.is_empty():
			continue
		var total_chars = 0
		for b in blocks:
			total_chars += str(b).length()
		if total_chars < 15:
			continue
		if ch_title.is_empty():
			ch_title = "Section " + str(ch_num)
		chapters.append({"title": ch_title.left(60), "blocks": blocks})
		ch_num += 1

	zr.close()
	if chapters.is_empty():
		return {"error": "No readable text chapters were found inside this EPUB."}
	return {"title": title, "author": author, "chapters": chapters}

static func _parse_plain_text(path: String) -> Dictionary:
	var raw = FileAccess.get_file_as_string(path)
	if raw.is_empty():
		return {"error": "File is empty or could not be opened."}
	raw = raw.replace("\r\n", "\n").replace("\r", "\n")
	var lines = raw.split("\n")
	var chapters: Array = []
	var cur_title = path.get_file().get_basename()
	var cur_blocks: Array = []
	var buf = ""

	var re_ch = RegEx.new()
	re_ch.compile("^(#+\\s+.+|Chapter\\s+\\d.*|CHAPTER\\s+\\d.*|Part\\s+\\d.*|الفصل\\s+.+)$")

	for raw_line in lines:
		var line = raw_line.strip_edges()
		if line.is_empty():
			if not buf.is_empty():
				cur_blocks.append(_escape_bbcode(buf))
				buf = ""
			continue
		if re_ch.search(line) != null and line.length() < 90:
			if not buf.is_empty():
				cur_blocks.append(_escape_bbcode(buf))
				buf = ""
			if not cur_blocks.is_empty():
				chapters.append({"title": cur_title, "blocks": cur_blocks})
				cur_blocks = []
			cur_title = line.trim_prefix("#").strip_edges()
			continue
		if buf.is_empty():
			buf = line
		else:
			buf += " " + line
		if cur_blocks.size() >= 28 and buf.length() > 40:
			cur_blocks.append(_escape_bbcode(buf))
			buf = ""
			chapters.append({"title": cur_title, "blocks": cur_blocks})
			cur_blocks = []
			cur_title = path.get_file().get_basename() + " (" + str(chapters.size() + 1) + ")"

	if not buf.is_empty():
		cur_blocks.append(_escape_bbcode(buf))
	if not cur_blocks.is_empty():
		chapters.append({"title": cur_title, "blocks": cur_blocks})
	if chapters.is_empty():
		return {"error": "No readable text found."}
	return {"title": path.get_file().get_basename(), "author": "", "chapters": chapters}

static func _normalize_zip_path(base_dir: String, href: String) -> String:
	var combined = href if base_dir.is_empty() else base_dir + "/" + href
	var parts = combined.replace("\\", "/").split("/")
	var out: Array = []
	for p in parts:
		if p.is_empty() or p == ".":
			continue
		elif p == "..":
			if not out.is_empty():
				out.pop_back()
		else:
			out.append(p)
	return "/".join(out)

static func _extract_heading(html: String) -> String:
	var re_h = RegEx.new()
	re_h.compile("<h[1-3][^>]*>([\\s\\S]*?)</h[1-3]>")
	var m = re_h.search(html)
	if m != null:
		var t = _decode_entities(_strip_tags(m.get_string(1))).strip_edges()
		if not t.is_empty():
			return t
	var re_ti = RegEx.new()
	re_ti.compile("<title[^>]*>([\\s\\S]*?)</title>")
	var mt = re_ti.search(html)
	if mt != null:
		var tt = _decode_entities(_strip_tags(mt.get_string(1))).strip_edges()
		if not tt.is_empty() and tt.to_lower() != "unknown":
			return tt
	return ""

static func _html_to_blocks(html: String) -> Array:
	var s = html
	var re_body = RegEx.new()
	re_body.compile("<body[^>]*>([\\s\\S]*?)</body>")
	var mb = re_body.search(s)
	if mb != null:
		s = mb.get_string(1)

	for tag in ["script", "style", "head", "svg"]:
		var rrm = RegEx.new()
		rrm.compile("<" + tag + "[^>]*>[\\s\\S]*?</" + tag + ">")
		s = rrm.sub(s, " ", true)

	var re_cmt = RegEx.new()
	re_cmt.compile("<!--[\\s\\S]*?-->")
	s = re_cmt.sub(s, " ", true)

	var re_ho = RegEx.new()
	re_ho.compile("<h[1-6][^>]*>")
	s = re_ho.sub(s, "\n\n@@H@@", true)
	var re_hc = RegEx.new()
	re_hc.compile("</h[1-6]>")
	s = re_hc.sub(s, "@@/H@@\n\n", true)

	var re_br = RegEx.new()
	re_br.compile("</?(?:p|div|li|blockquote|section|article|tr|br)[^>]*>")
	s = re_br.sub(s, "\n\n", true)

	s = _strip_tags(s)
	s = _decode_entities(s)
	s = s.replace("\r\n", "\n").replace("\r", "\n")

	var out: Array = []
	var chunks = s.split("\n\n")
	var re_ws = RegEx.new()
	re_ws.compile("[ \\t\\n]+")
	for c in chunks:
		var t = re_ws.sub(c, " ", true).strip_edges()
		if t.is_empty():
			continue
		var is_h = t.begins_with("@@H@@")
		t = t.replace("@@H@@", "").replace("@@/H@@", "").strip_edges()
		if t.is_empty():
			continue
		var safe = _escape_bbcode(t)
		if is_h:
			out.append("[b]" + safe + "[/b]")
		else:
			out.append(safe)
	return out

static func _strip_tags(s: String) -> String:
	var re = RegEx.new()
	re.compile("<[^>]+>")
	return re.sub(s, " ", true)

static func _escape_bbcode(s: String) -> String:
	return s.replace("[", "[lb]")

static func _decode_entities(s: String) -> String:
	var r = s
	r = r.replace("&nbsp;", " ")
	r = r.replace("&lt;", "<")
	r = r.replace("&gt;", ">")
	r = r.replace("&quot;", "\"")
	r = r.replace("&apos;", "'")
	r = r.replace("&#39;", "'")
	r = r.replace("&mdash;", "—")
	r = r.replace("&ndash;", "–")
	r = r.replace("&hellip;", "…")
	r = r.replace("&lsquo;", "‘")
	r = r.replace("&rsquo;", "’")
	r = r.replace("&ldquo;", "“")
	r = r.replace("&rdquo;", "”")
	r = r.replace("&amp;", "&")
	var re_dec = RegEx.new()
	re_dec.compile("&#(\\d+);")
	for m in re_dec.search_all(r):
		var code = int(m.get_string(1))
		if code > 0 and code < 65536:
			r = r.replace(m.get_string(0), char(code))
	var re_hex = RegEx.new()
	re_hex.compile("&#[xX]([0-9a-fA-F]+);")
	for m in re_hex.search_all(r):
		var code = m.get_string(1).hex_to_int()
		if code > 0 and code < 65536:
			r = r.replace(m.get_string(0), char(code))
	return r
