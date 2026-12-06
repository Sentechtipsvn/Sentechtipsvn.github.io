#!/usr/bin/env python3
"""Verify indexes, all .deb bytes, depictions, and Release checksums."""
import bz2
import gzip
import hashlib
from html import escape
from html.parser import HTMLParser
import json
import lzma
from pathlib import Path
import subprocess
from urllib.parse import urlsplit
from build_repo import ROOT, SITE, parse_control, support_url, catalog_versions
from web_pages import HOME_DESCRIPTION, SOCIAL_IMAGE_PATH, social_metadata, x_profile_url


def check(ok, message):
    if not ok:
        raise ValueError(message)


class SourceLinks(HTMLParser):
    def __init__(self):
        super().__init__()
        self.source = ''
        self.in_source = False
        self.add_links = []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == 'code' and attrs.get('id') == 'source':
            self.in_source = True
        if tag == 'a' and attrs.get('href', '').startswith('sileo://source/'):
            self.add_links.append(attrs['href'])

    def handle_endtag(self, tag):
        if tag == 'code':
            self.in_source = False

    def handle_data(self, data):
        if self.in_source:
            self.source += data


class PublicPage(HTMLParser):
    def __init__(self):
        super().__init__()
        self.links = []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        check('download' not in attrs, 'Web downloads must not be exposed')
        if tag == 'a':
            self.links.append(attrs.get('href', ''))


HANDBOOK_LINKS = {
    'https://ios.cfw.guide/faq/',
    'https://getsileo.app/',
    'https://support.apple.com/en-ie/guide/iphone/iph9385bb26a/27/ios/27',
    'https://support.apple.com/en-us/118106',
    'https://www.hlbank.com.vn/vi/about-us/news-and-updates/discontinuation-of-hlb-connect-services-on-at-risk-devices.html',
    'https://ellekit.space/dopamine/',
    'https://palera.in/',
    'https://docs.palera.in/installing-palera1n/',
    'https://ios.cfw.guide/get-started/select-iphone/',
    'https://ios.cfw.guide/get-started/',
    'https://support.apple.com/vi-vn/108366',
    'https://ios.cfw.guide/installing-dopamine/',
    'https://ios.cfw.guide/installing-dopamine-trollstore/',
}

def verify_public_pages(catalog):
    canonical = catalog['canonical_url'].rstrip('/') + '/'
    support = support_url(catalog)
    profile = x_profile_url(catalog)
    add_source = 'sileo://source/' + canonical
    active_guides = {item['guide_path'] for item in catalog['packages']}
    upcoming = {item['guide_path']: item for item in catalog.get('coming_soon', [])}
    entries = {item['guide_path']: item for item in catalog['packages'] + list(upcoming.values())}
    guides = set(entries)
    check(not active_guides.intersection(upcoming), 'Active and upcoming guides must be disjoint')
    image = (SITE / SOCIAL_IMAGE_PATH).read_bytes()
    check(image.startswith(b'\xff\xd8') and image.endswith(b'\xff\xd9'), 'Invalid social preview JPEG')
    check(0 < len(image) < 500_000, 'Social preview JPEG exceeds size budget')
    for relative in ['index.html', *guides]:
        content = (SITE / relative).read_text()
        title = 'Sentechtipsvn · Tweak cho iPhone' if relative == 'index.html' else entries[relative]['name'] + ' · Chi tiết'
        description = HOME_DESCRIPTION if relative == 'index.html' else entries[relative]['summary']
        expected = social_metadata(title, description, canonical, '' if relative == 'index.html' else relative)
        head = content.split('</head>', 1)[0]
        check(expected in head and head.count('property="og:image"') == 1 and head.count('name="twitter:card"') == 1, f'Invalid social metadata: {relative}')
        page = PublicPage()
        page.feed(content)
        allowed = {support, profile, add_source, './'} | guides | HANDBOOK_LINKS if relative == 'index.html' else {profile, '../'} if relative in upcoming else {profile, add_source, '../'}
        if relative in active_guides:
            variant_links = {'../' + v['guide_path'] for v in entries[relative].get('firmware_variants', [])}
            check(variant_links <= set(page.links), f'Missing firmware guide: {relative}')
            allowed |= variant_links
        check(set(page.links) <= allowed, f'Unexpected public link: {relative}')
        check((add_source in page.links) == (relative not in upcoming), f'Incorrect install availability: {relative}')
        check('github.com' not in content and '.deb' not in content, f'Source/download reference: {relative}')
        check('© 2026 Sentechtipsvn' in content, f'Missing copyright year: {relative}')
        if relative == 'index.html':
            check(profile in page.links and HANDBOOK_LINKS <= set(page.links), 'Missing handbook or X links')
            check('<details class="handbook" id="handbook">' in content and content.count('class="handbook-topic"') == 12, 'Missing handbook sections')
            check(content.count('class="details"') == len(active_guides), 'Missing active detail buttons')
            check(content.count('class="card coming-soon"') == len(upcoming), 'Incorrect coming-soon cards')
            check(content.count('<span class="coming-soon-label">Sắp ra mắt</span>') == len(upcoming), 'Missing coming-soon labels')
            check(support in page.links and '>Liên hệ</a>' in content, 'Home contact must open the approved email')
            check('Liên hệ qua email' not in content, 'Home contact label must be concise')
            count = f'{len(active_guides)} gói'
            if upcoming:
                count += f' · {len(upcoming)} sắp ra mắt'
            check(f'<p class="package-count">{count}</p></footer>' in content, 'Incorrect footer count')
        elif relative in upcoming:
            check(profile in page.links and 'coming-soon-install" type="button" disabled' in content, 'Missing disabled release button')
            check(escape(upcoming[relative]['release_notice']) in content, 'Missing release notice')
            check(all(escape(feature) in content for feature in upcoming[relative]['features']), 'Missing planned features')
        else:
            check(profile in page.links and 'mailto:' not in content and catalog['support_email'] not in content, 'Details footer must use X instead of email')
            check(all(label in content for label in ['Giới thiệu', 'Chức năng chính', 'iOS hỗ trợ']), 'Missing detail section')
            check(content.index('iOS hỗ trợ') < content.index('Thêm nguồn vào Sileo'), 'Source button must follow details')


def main():
    catalog = json.loads((ROOT / 'catalog.json').read_text())
    verify_public_pages(catalog)
    canonical = catalog['canonical_url'].rstrip('/') + '/'
    page = SourceLinks()
    page.feed((SITE / 'index.html').read_text())
    check(canonical == canonical.lower(), 'Sileo source must survive URL lowercasing')
    check(page.source == canonical, 'Copy source address must use canonical_url, not Pages base URL')
    check(page.add_links == ['sileo://source/' + canonical], 'Add to Sileo must use canonical_url')
    data = (SITE / 'Packages').read_bytes()
    for name, decode in [('Packages.gz', gzip.decompress), ('Packages.bz2', bz2.decompress), ('Packages.xz', lzma.decompress)]:
        check(decode((SITE / name).read_bytes()) == data, f'Compressed index differs: {name}')
    expected = catalog_versions(catalog['packages'])
    seen = set()
    public = json.loads((SITE / 'packages.json').read_text())
    check(public['source'] == canonical, 'Public source metadata must use canonical_url')
    upcoming = catalog.get('coming_soon', [])
    check({item['slug'] for item in public.get('coming_soon', [])} == {item['slug'] for item in upcoming}, 'Incorrect upcoming public metadata')
    check(all('file' not in item and 'previous_downloads' not in item for item in public.get('coming_soon', [])), 'Upcoming metadata exposes package file')
    for item in upcoming:
        check(item['release_status'] == 'coming_soon', 'Invalid upcoming state')
        check(item['package'] not in {entry['package'] for entry in catalog['packages']}, 'Upcoming package is active')
        for filename in [item['file'], *item.get('previous_downloads', {})]:
            check(not (SITE / 'debs' / filename).exists() and not (SITE / 'archive' / filename).exists(), f'Upcoming package still downloadable: {filename}')
    for paragraph in data.decode().strip().split('\n\n'):
        entry = parse_control(paragraph)
        key = entry['Package'], entry['Version'], entry['Architecture']
        check(key not in seen, 'Duplicate package/version/architecture')
        seen.add(key)
        relative = entry['Filename']
        check(key in expected and relative == './' + expected[key]['file'] and not Path(relative).is_absolute() and '..' not in Path(relative).parts, 'Invalid package filename')
        path = SITE / relative
        raw = path.read_bytes()
        check(len(raw) == int(entry['Size']), 'Deb size mismatch')
        for field, alg in [('MD5sum', 'md5'), ('SHA1', 'sha1'), ('SHA256', 'sha256')]:
            check(hashlib.new(alg, raw).hexdigest() == entry[field], f'Deb {field} mismatch')
        control = parse_control(subprocess.run(['dpkg-deb', '-f', str(path)], check=True, capture_output=True, text=True).stdout)
        for field in ['Package', 'Name', 'Version', 'Architecture', 'Depends']:
            check(control[field] == entry[field], f'Index overrides actual {field}')
        check(entry['Architecture'] == 'iphoneos-arm64', 'Unexpected architecture')
        check(entry['SileoDepiction'] == canonical + expected[key]['depiction_path'], 'Unexpected native depiction URL')
        depiction_path = SITE / expected[key]['depiction_path']
        depiction = json.loads(depiction_path.read_text())
        guide_path = expected[key]['guide_path']
        check(entry['Depiction'].endswith('/' + guide_path) and entry['Homepage'] == entry['Depiction'], 'Unexpected guide URL')
        actions = [view['action'] for tab in depiction['tabs'] for view in tab['views'] if 'action' in view]
        check(entry['Depiction'] in actions and support_url(catalog) in actions, 'Missing details/email button')
        check(set(actions) <= {entry['Depiction'], support_url(catalog)}, 'Unexpected Sileo depiction action')
        check(depiction['class'] == 'DepictionTabView' and len(depiction['tabs']) == 2, 'Invalid native depiction')
        check((SITE / 'icons' / Path(urlsplit(entry['Icon']).path).name).is_file(), 'Missing icon')
    published = catalog_versions(public['packages'])
    check(seen == expected.keys() == published.keys() and len(catalog['packages']) == len(public['packages']),
          'Package identities differ between indexes and catalog')
    for key in seen:
        check(expected[key]['file'] == published[key]['file'], 'Public metadata has wrong filename')
    for item in catalog['packages']:
        for name, digest in item.get('previous_downloads', {}).items():
            check(Path(name).name == name and name != item['file'], 'Invalid old download name')
            check(hashlib.sha256((SITE / 'debs' / name).read_bytes()).hexdigest() == digest,
                  f'Old Sileo download missing or changed: {name}')
        guide = SITE / item['guide_path']
        check(guide.is_file(), 'Missing package guide')
        check(all(escape(feature) in guide.read_text() for feature in item['features']), 'Missing main features')
    release = parse_control((SITE / 'Release').read_text())
    check(release['Architectures'] == 'iphoneos-arm64', 'Wrong Release architecture')
    check('Components' in release and release['Components'].strip() == 'main', 'Sileo 2.5.1 requires Components in Release')
    check(release.get('Origin') == 'Sentechtipsvn Tweak', 'Missing repository display name')
    for field, alg in [('MD5Sum', 'md5'), ('SHA256', 'sha256'), ('SHA512', 'sha512')]:
        for line in release[field].strip().splitlines():
            digest, size, name = line.split()
            raw = (SITE / name).read_bytes()
            check(len(raw) == int(size) and hashlib.new(alg, raw).hexdigest() == digest, f'Release checksum mismatch: {name}')
    print(f'PASS: {len(seen)} package identities/versions, .deb bytes, native depictions, icons, compressed indexes, Release hashes.')


if __name__ == '__main__':
    main()

