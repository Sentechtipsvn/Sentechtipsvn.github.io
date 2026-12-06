#!/usr/bin/env python3
"""Build a flat, rootless APT source and Sileo native depictions. Stdlib only."""
import argparse
import bz2
import datetime
import gzip
import hashlib
import json
import lzma
from pathlib import Path
import subprocess
from urllib.parse import urlsplit
from web_pages import write_guide, write_web, x_profile_url

ROOT = Path(__file__).resolve().parents[1]
SITE = ROOT


def parse_control(text):
    result = {}
    key = None
    for line in text.splitlines():
        if line.startswith((' ', '\t')):
            if key is None:
                raise ValueError('Continuation without field')
            result[key] += '\n' + line
        elif line:
            key, value = line.split(':', 1)
            if key in result:
                raise ValueError(f'Duplicate control field: {key}')
            result[key] = value.lstrip()
    return result


def run(*args, **kwargs):
    return subprocess.run(args, check=True, capture_output=True, text=True, **kwargs).stdout


def support_url(catalog):
    email = catalog['support_email']
    if email != 'hongocsen@icloud.com':
        raise ValueError('Only the approved support email may be published')
    return 'mailto:' + email


def catalog_versions(entries):
    """Map each published Debian version to its own payload and depiction."""
    versions = {}
    for package in entries:
        primary = {**package, 'file': 'debs/' + package['file'],
                   'depiction_path': 'depictions/' + package['slug'] + '.json'}
        for version in [primary, *package.get('firmware_variants', [])]:
            key = (package['package'], version['version'], 'iphoneos-arm64')
            if key in versions:
                raise ValueError(f'Duplicate package version: {key}')
            versions[key] = version
    return versions


def firmware_paragraph(package, variant, base):
    path = SITE / variant['file']
    raw = path.read_bytes()
    fields = parse_control(run('dpkg-deb', '--field', path))
    firmware = [dep.strip() for dep in fields['Depends'].split(',') if dep.strip().startswith('firmware ')]
    if (fields['Package'], fields['Version'], fields['Architecture']) != (package['package'], variant['version'], 'iphoneos-arm64'):
        raise ValueError(f'Unexpected firmware build: {path.name}')
    if firmware != variant['firmware'] or hashlib.sha256(raw).hexdigest() != variant['sha256']:
        raise ValueError(f'Unexpected firmware or package bytes: {path.name}')
    fields.update(Filename='./' + variant['file'], Size=len(raw), MD5sum=hashlib.md5(raw).hexdigest(),
                  SHA1=hashlib.sha1(raw).hexdigest(), SHA256=variant['sha256'], Homepage=base + variant['guide_path'],
                  Icon=base + 'icons/' + package['icon'], Depiction=base + variant['guide_path'],
                  SileoDepiction=base + variant['depiction_path'])
    return '\n'.join(f'{k}: {v}' for k, v in fields.items())


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--base-url', help='Asset/download URL for this deployment; Sileo always uses canonical_url')
    args = parser.parse_args()
    catalog = json.loads((ROOT / 'catalog.json').read_text())
    source_url = catalog['canonical_url'].rstrip('/') + '/'
    source_parts = urlsplit(source_url)
    if source_parts.scheme != 'https' or source_parts.query or source_parts.fragment or source_url != source_url.lower():
        raise ValueError('Sileo canonical source must be a lowercase HTTPS directory')
    base = (args.base_url or source_url).rstrip('/') + '/'
    parsed = urlsplit(base)
    if parsed.scheme != 'https' or parsed.query or parsed.fragment:
        raise ValueError('Base URL must be an HTTPS directory without query/fragment')
    (SITE / 'depictions').mkdir(parents=True, exist_ok=True)
    (SITE / 'guides').mkdir(parents=True, exist_ok=True)
    entries = catalog['packages']
    by_id = {e['package']: e for e in entries}
    if len(by_id) != len(entries):
        raise ValueError('Duplicate package ID in catalog')
    previous = {name: digest for e in entries for name, digest in e.get('previous_downloads', {}).items()}
    active = {e['file'] for e in entries}
    actual = {p.name for p in (SITE / 'debs').glob('*.deb')}
    if actual != active | previous.keys() or active.intersection(previous):
        raise ValueError('Package files differ from the active and retained downloads in the catalog')
    for name, digest in previous.items():
        if hashlib.sha256((SITE / 'debs' / name).read_bytes()).hexdigest() != digest:
            raise ValueError(f'Retained package changed: {name}')
    scanned = run('dpkg-scanpackages', '--multiversion', 'debs', cwd=SITE)
    paragraphs = []
    public = []
    for paragraph in scanned.strip().split('\n\n'):
        fields = parse_control(paragraph)
        if Path(fields['Filename']).name in previous:
            continue
        e = by_id[fields['Package']]
        if fields['Version'] != e['version'] or fields['Architecture'] != 'iphoneos-arm64':
            raise ValueError(f'Unexpected version/architecture: {e["name"]}')
        path = SITE / fields['Filename']
        if path.name != e['file']:
            raise ValueError('Catalog filename does not match actual deb')
        required_firmware = e.get('firmware', ['firmware (>= 15.8.8)', 'firmware (<< 15.8.9)'])
        firmware = [item.strip() for item in fields.get('Depends', '').split(',') if item.strip().startswith('firmware ')]
        if firmware != required_firmware or fields.get('Name') != e['name']:
            raise ValueError(f'Package name or firmware differs from catalog: {path.name}')
        fields['Filename'] = './debs/' + path.name
        fields['Homepage'] = base + e['guide_path']
        fields['Icon'] = base + 'icons/' + e['icon']
        guide = base + e['guide_path']
        write_guide(e, x_profile_url(catalog), source_url)
        fields['Depiction'] = guide
        fields['SileoDepiction'] = base + 'depictions/' + e['slug'] + '.json'
        paragraphs.append('\n'.join(f'{k}: {v}' for k, v in fields.items()))
        description = e['summary'] + '\n\n' + '\n'.join('- ' + f for f in e['features'])
        depiction = {'class': 'DepictionTabView', 'minVersion': '0.4', 'tintColor': '#168A61', 'tabs': [
            {'class': 'DepictionStackView', 'tabname': 'Giới thiệu', 'views': [
                {'class': 'DepictionHeaderView', 'title': e['name']},
                {'class': 'DepictionMarkdownView', 'markdown': description},
                {'class': 'DepictionTableTextView', 'title': 'Phiên bản', 'text': e['version']},
                {'class': 'DepictionTableTextView', 'title': 'Thiết bị', 'text': e.get('device', 'iPhone 7 Plus')},
                {'class': 'DepictionTableTextView', 'title': 'Hệ điều hành', 'text': e.get('system', 'iOS 15.8.8')},
                {'class': 'DepictionTableTextView', 'title': 'Môi trường', 'text': e.get('environment', 'Dopamine rootless · arm64')},
                {'class': 'DepictionSubheaderView', 'title': 'Tình trạng kiểm thử'},
                {'class': 'DepictionMarkdownView', 'markdown': e['status'] + '\n\n' + e.get('install', 'Respring sau khi cài.')},
                {'class': 'DepictionTableButtonView', 'title': 'Chi tiết', 'action': guide, 'openExternal': 1},
                {'class': 'DepictionTableButtonView', 'title': 'Liên hệ qua email', 'action': support_url(catalog), 'openExternal': 1}
            ]},
            {'class': 'DepictionStackView', 'tabname': 'Thay đổi', 'views': [
                {'class': 'DepictionHeaderView', 'title': e['version']},
                {'class': 'DepictionMarkdownView', 'markdown': '\n'.join('- ' + c for c in e['changelog'])}
            ]}
        ]}
        (SITE / 'depictions' / (e['slug'] + '.json')).write_text(json.dumps(depiction, ensure_ascii=False, indent=2) + '\n')
        public.append({**e, 'size': path.stat().st_size,
                       'sha256': hashlib.sha256(path.read_bytes()).hexdigest(), 'guide': guide})
    for package in entries:
        for variant in package.get('firmware_variants', []):
            paragraphs.append(firmware_paragraph(package, variant, base))
    packages = ('\n\n'.join(paragraphs) + '\n\n').encode()
    (SITE / 'Packages').write_bytes(packages)
    (SITE / 'Packages.gz').write_bytes(gzip.compress(packages, mtime=0))
    (SITE / 'Packages.bz2').write_bytes(bz2.compress(packages))
    (SITE / 'Packages.xz').write_bytes(lzma.compress(packages))
    date = datetime.datetime.now(datetime.timezone.utc).strftime('%a, %d %b %Y %H:%M:%S UTC')
    release = ['Origin: Sentechtipsvn Tweak', 'Label: Sentechtipsvn Tweak',
               'Suite: stable', 'Codename: sentechtipsvn', 'Version: 1.0', 'Components: main',
               'Architectures: iphoneos-arm64', 'Description: Personal rootless tweaks by Sentechtipsvn', 'Date: ' + date]
    index_names = ['Packages', 'Packages.gz', 'Packages.bz2', 'Packages.xz']
    for label, algorithm in [('MD5Sum', 'md5'), ('SHA256', 'sha256'), ('SHA512', 'sha512')]:
        release.append(label + ':')
        for name in index_names:
            data = (SITE / name).read_bytes()
            release.append(f' {hashlib.new(algorithm, data).hexdigest()} {len(data)} {name}')
    (SITE / 'Release').write_text('\n'.join(release) + '\n')
    (SITE / '.nojekyll').touch()
    write_web(catalog, public, source_url)
    print(f'Built {len(public)} packages for {base}')




if __name__ == '__main__':
    main()

