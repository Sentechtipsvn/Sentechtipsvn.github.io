"""Render the public catalog and details without package download links."""
from html import escape
import json
from pathlib import Path

SITE = Path(__file__).resolve().parents[1]
ASSET_VERSION = '20261205-coming-soon'


def x_profile_url(catalog):
    url = catalog['x_profile_url']
    if url != 'https://x.com/Sentechtips_VN':
        raise ValueError('Only the approved X profile may be published')
    return url


def icon(name):
    paths = {
        'sun': '<circle cx="12" cy="12" r="4"/><path d="M12 2v2m0 16v2M2 12h2m16 0h2M4.9 4.9l1.4 1.4m11.4 11.4 1.4 1.4M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"/>',
        'moon': '<path d="M20.5 14A8.5 8.5 0 0 1 10 3.5 8.5 8.5 0 1 0 20.5 14Z"/>',
        'copy': '<rect x="8" y="8" width="12" height="13" rx="3"/><path d="M15 8V5a2 2 0 0 0-2-2H5a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h3"/>',
        'link': '<path d="m10 13 4-4m-6 6-1 1a4.2 4.2 0 0 1-6-6l4-4a4.2 4.2 0 0 1 6 0m2 2 1-1a4.2 4.2 0 0 1 6 6l-4 4a4.2 4.2 0 0 1-6 0"/>',
        'back': '<path d="m14 5-7 7 7 7"/>',
        'check': '<path d="m5 12 4 4L19 6"/>',
        'x': '<path d="M4 3h4l12 18h-4L4 3Zm0 18 7-8m2-2 7-8"/>',
    }
    return f'<svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">{paths[name]}</svg>'


def theme_control():
    return f'''<div class="theme-control" role="group" aria-label="Giao diện">
<button type="button" data-set-theme="light" aria-label="Giao diện sáng" aria-pressed="false">{icon('sun')}</button>
<button type="button" data-set-theme="dark" aria-label="Giao diện tối" aria-pressed="false">{icon('moon')}</button>
</div>'''


SOCIAL_IMAGE_PATH = 'assets/social-preview-20261203.jpg'
SOCIAL_IMAGE_ALT = 'Logo S sừng Kim Ngưu màu xanh Forest, Sentechtipsvn — Tweak cho iPhone jailbreak.'
HOME_DESCRIPTION = 'Khám phá tweak, giao diện và tiện ích dành cho iPhone jailbreak rootless. Cài đặt qua Sileo, tra cứu tương thích và cẩm nang bảo mật.'


def social_metadata(title, description, source_url, relative=''):
    base = source_url.rstrip('/') + '/'
    url = base + relative
    image = base + SOCIAL_IMAGE_PATH
    pairs = [
        ('name', 'description', description),
        ('property', 'og:type', 'website'),
        ('property', 'og:locale', 'vi_VN'),
        ('property', 'og:site_name', 'Sentechtipsvn'),
        ('property', 'og:title', title),
        ('property', 'og:description', description),
        ('property', 'og:url', url),
        ('property', 'og:image', image),
        ('property', 'og:image:secure_url', image),
        ('property', 'og:image:type', 'image/jpeg'),
        ('property', 'og:image:width', '1200'),
        ('property', 'og:image:height', '630'),
        ('property', 'og:image:alt', SOCIAL_IMAGE_ALT),
        ('name', 'twitter:card', 'summary_large_image'),
        ('name', 'twitter:site', '@Sentechtips_VN'),
        ('name', 'twitter:title', title),
        ('name', 'twitter:description', description),
        ('name', 'twitter:image', image),
        ('name', 'twitter:image:alt', SOCIAL_IMAGE_ALT),
    ]
    return '\n'.join([f'<link rel="canonical" href="{escape(url)}">'] + [
        f'<meta {kind}="{key}" content="{escape(value)}">' for kind, key, value in pairs
    ])


def page_head(title, prefix='', *, source_url, description, relative=''):
    return f'''<!doctype html>
<html lang="vi"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<meta name="color-scheme" content="light dark">
<meta name="theme-color" content="#f1f8f4">
<title>{escape(title)}</title>
{social_metadata(title, description, source_url, relative)}
<link rel="icon" href="{prefix}CydiaIcon.png">
<script>try{{var t=localStorage.getItem('sen-repo-theme');if(t==='light'||t==='dark')document.documentElement.dataset.theme=t;}}catch(e){{}}</script>
<link rel="stylesheet" href="{prefix}assets/site.css?v={ASSET_VERSION}">
<script src="{prefix}assets/site.js?v={ASSET_VERSION}" defer></script>
</head>'''


def write_guide(entry, profile, source_url):
    title = escape(entry['name'])
    version = escape(entry['version'].replace('~beta', ' · beta '))
    system = entry.get('system', 'iOS 15.8.8')
    system_title = system.split(' theo ')[0]
    qualification = 'Theo ' + system.split(' theo ', 1)[1] if ' theo ' in system else ''
    features = ''.join(f'<li>{icon("check")}<span>{escape(feature)}</span></li>' for feature in entry['features'])
    device = escape(entry.get('device', 'iPhone 7 Plus'))
    environment = escape(entry.get('environment', 'Dopamine rootless · arm64'))
    variants = entry.get('variants', [])
    extra = ''
    if variants:
        extra = '<section class="panel"><h2>Phiên bản theo iOS</h2><p>Chọn đúng phiên bản trong Sileo. Bản gốc: ' + version + ' · ' + escape(system) + '.</p>'
        for variant in variants:
            variant_version = escape(variant['version'].replace('~beta', ' · beta '))
            extra += '<h3>' + variant_version + ' · ' + escape(variant['system']) + '</h3>'
            extra += '<p class="muted">' + escape(variant['device']) + ' · ' + escape(variant['environment']) + '</p>'
            extra += '<ul class="feature-list">' + ''.join('<li>' + icon('check') + '<span>' + escape(feature) + '</span></li>' for feature in variant['features']) + '</ul>'
            extra += '<p>' + escape(variant['status']) + '</p><p>' + escape(variant['install']) + '</p>'
        extra += '</section>'
        version += ' / ' + escape(variants[-1]['version'].replace('~beta', ' · beta '))
    guide = page_head(entry['name'] + ' · Chi tiết', '../', source_url=source_url, description=entry['summary'], relative=entry['guide_path']) + f'''
<body><main class="shell detail-page">
<nav class="topbar detail-nav" aria-label="Điều hướng"><a class="back" href="../">{icon('back')}<span>Tất cả tiện ích</span></a>{theme_control()}</nav>
<header class="package-header"><img class="package-icon" src="../icons/{escape(entry['icon'])}" alt="" width="84" height="84">
<div><h1>{title}</h1><p class="package-version">Phiên bản {version}</p><span class="badge">Jailbreak rootless</span></div></header>
<div class="detail-sections">
<section class="panel"><h2>Giới thiệu</h2><p>{escape(entry['summary'])}</p></section>
<section class="panel"><h2>Chức năng chính</h2><ul class="feature-list">{features}</ul></section>
<section class="panel compatibility"><h2>iOS hỗ trợ</h2><p class="system-title">{escape(system_title)}</p>
{f'<p class="muted">{escape(qualification)}</p>' if qualification else ''}<p class="muted">{device} · {environment}</p></section>
<section class="panel"><h2>Tình trạng kiểm thử</h2><p>{escape(entry["status"])}</p><p class="compatibility-note">Điều kiện khai báo không đồng nghĩa đã kiểm thử trên mọi thiết bị.</p></section>
{extra}
</div>
<div class="install"><a class="primary" href="sileo://source/{escape(source_url)}">Thêm nguồn vào Sileo</a><p>Cài đặt và cập nhật trong Sileo.</p></div>
<footer class="site-footer detail-footer"><a class="x-profile" href="{escape(profile)}" rel="noopener noreferrer" aria-label="Sentechtipsvn trên X">{icon('x')}<span>Theo dõi trên X</span></a><span>© 2026 Sentechtipsvn</span></footer>
</main></body></html>
'''
    (SITE / entry['guide_path']).write_text(guide)


def write_coming_soon_guide(entry, profile, source_url):
    title = escape(entry['name'])
    features = ''.join(f'<li>{icon("check")}<span>{escape(feature)}</span></li>' for feature in entry['features'])
    guide = page_head(entry['name'] + ' · Chi tiết', '../', source_url=source_url, description=entry['summary'], relative=entry['guide_path']) + f'''
<body><main class="shell detail-page">
<nav class="topbar detail-nav" aria-label="Điều hướng"><a class="back" href="../">{icon('back')}<span>Tất cả tiện ích</span></a>{theme_control()}</nav>
<header class="package-header"><img class="package-icon" src="../icons/{escape(entry['icon'])}" alt="" width="84" height="84">
<div><h1>{title}</h1><p class="package-version"><span class="coming-soon-label">Sắp ra mắt</span></p></div></header>
<div class="detail-sections">
<section class="panel"><h2>Giới thiệu</h2><p>{escape(entry['summary'])}</p></section>
<section class="panel"><h2>Chức năng dự kiến</h2><ul class="feature-list">{features}</ul></section>
<section class="panel"><h2>Trạng thái phát hành</h2><p>{escape(entry['release_notice'])}</p></section>
</div>
<div class="install"><button class="coming-soon-label coming-soon-install" type="button" disabled>Sắp ra mắt</button><p>Chưa mở tải xuống.</p></div>
<footer class="site-footer detail-footer"><a class="x-profile" href="{escape(profile)}" rel="noopener noreferrer" aria-label="Sentechtipsvn trên X">{icon('x')}<span>Theo dõi trên X</span></a><span>© 2026 Sentechtipsvn</span></footer>
</main></body></html>
'''
    (SITE / entry['guide_path']).write_text(guide)


def write_web(catalog, public, source_url):
    upcoming = catalog.get('coming_soon', [])
    preview_keys = ('slug', 'name', 'icon', 'summary', 'features', 'guide_path', 'card_summary', 'release_status', 'release_notice')
    previews = [{key: entry[key] for key in preview_keys if key in entry} for entry in upcoming]
    (SITE / 'packages.json').write_text(json.dumps({'name': catalog['name'], 'source': source_url, 'packages': public, 'coming_soon': previews}, ensure_ascii=False, indent=2) + '\n')
    for entry in upcoming:
        write_coming_soon_guide(entry, x_profile_url(catalog), source_url)
    cards = []
    entries = public + previews
    by_slug = {entry['slug']: entry for entry in entries}
    order = ['senlyrics', 'iparanger-vn', 'quickcontrol', 'senswipe', 'sharewifi']
    ordered = [by_slug[slug] for slug in order if slug in by_slug]
    ordered.extend(entry for entry in entries if entry['slug'] not in order)
    for entry in ordered:
        if entry.get('release_status') == 'coming_soon':
            cards.append(f'''<article class="card coming-soon">
<img class="app-icon" src="icons/{escape(entry['icon'])}" alt="" width="52" height="52" loading="lazy" decoding="async">
<div class="card-copy"><h3><a href="{escape(entry['guide_path'])}">{escape(entry['name'])}</a></h3>
<p class="summary">{escape(entry.get('card_summary', entry['summary']))}</p></div>
<span class="coming-soon-label">Sắp ra mắt</span></article>''')
            continue
        version = entry['version'].replace('~beta', ' · beta ')
        system = entry.get('system', 'iOS 15.8.8')
        ios_badge = system.split(' theo ')[0].replace(' trở lên', '+')
        if entry.get('variants'):
            version = entry['variants'][-1]['version'].replace('~beta', ' · beta ')
            ios_badge = ' / '.join([ios_badge, *[v['system'].removeprefix('iOS ') for v in entry['variants']]])
            system = ' / '.join([system, *[v['system'] + ' (beta)' for v in entry['variants']]])
        cards.append(f'''<article class="card">
<img class="app-icon" src="icons/{escape(entry['icon'])}" alt="" width="52" height="52" loading="lazy" decoding="async">
<div class="card-copy"><h3><a href="{escape(entry['guide_path'])}">{escape(entry['name'])}</a></h3>
<div class="metadata"><span class="version">{escape(version)}</span><span class="badge" title="{escape(system)}">{escape(ios_badge)}</span></div>
<p class="summary">{escape(entry.get('card_summary', entry['summary']))}</p></div>
<a class="details" href="{escape(entry['guide_path'])}" aria-label="Chi tiết {escape(entry['name'])}">Chi tiết</a></article>''')
    count = f'{len(public)} gói'
    if upcoming:
        count += f' · {len(upcoming)} sắp ra mắt'
    page = page_head('Sentechtipsvn · Tweak cho iPhone', source_url=source_url, description=HOME_DESCRIPTION) + f'''
<body><main class="shell home-page">
<header>
<div class="topbar"><a class="brand" href="./" aria-label="Sentechtipsvn — Trang chủ"><span class="brand-logo"><img src="CydiaIcon.png" alt="" width="42" height="42"></span><span><strong>Sentechtipsvn</strong><span class="brand-label">iOS TWEAKS · REPOSITORY</span></span></a>{theme_control()}</div>
<div class="hero"><p class="lead">Tiện ích dành cho iPhone jailbreak. <span class="badge">Rootless</span></p>
<div class="actions"><a class="primary" href="sileo://source/{escape(source_url)}">Thêm vào Sileo</a><details class="handbook" id="handbook"><summary class="secondary">Bạn nên biết</summary>{(SITE / 'assets/jailbreak-handbook.html').read_text().rstrip()}</details></div>
<button type="button" id="copy" class="source-address" aria-label="Sao chép địa chỉ nguồn"><span class="copy-symbol" aria-hidden="true">{icon('link')}{icon('check')}</span><code id="source">{escape(source_url)}</code></button>
<p id="copied" class="copy-status" role="status" aria-live="polite"></p></div>
</header>
<section class="catalog" aria-labelledby="catalog-title"><h2 id="catalog-title">Khám phá tiện ích</h2><div class="grid">{''.join(cards)}</div></section>
<aside class="trust-note"><strong>Minh bạch trước khi cài đặt</strong><p>Kiểm tra phiên bản, môi trường rootless và tình trạng kiểm thử trong từng tiện ích. Cài đặt qua Sileo.</p></aside>
<footer class="site-footer home-footer"><div class="footer-line"><a href="{escape(x_profile_url(catalog))}" rel="noopener noreferrer">X · @Sentechtips_VN ↗</a><a href="mailto:{escape(catalog['support_email'])}">Liên hệ</a></div><p class="copyright">© 2026 Sentechtipsvn</p><p class="package-count">{count}</p></footer>
</main></body></html>
'''
    (SITE / 'index.html').write_text(page)
