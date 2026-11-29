#!/usr/bin/env python3
"""Export pinned HyDE Git objects, never a Windows working-tree copy."""
import argparse
import hashlib
import pathlib
import subprocess
import tarfile

REVISION = 'fa2fd57afc7203b1b5653d3271f3a57ea3873f97'


def export(repository, destination):
    repository = pathlib.Path(repository).resolve()
    destination = pathlib.Path(destination).resolve()
    destination.parent.mkdir(parents=True, exist_ok=True)
    temporary = destination.with_suffix(destination.suffix + '.partial')
    try:
        # git archive preserves committed LF bytes and Unix executable modes,
        # regardless of the host's core.autocrlf or filesystem permissions.
        with temporary.open('wb') as output:
            subprocess.run(['git', '-c', 'core.autocrlf=false', '-c', 'core.eol=lf',
                            '-C', str(repository), 'archive',
                            '--format=tar', REVISION], stdout=output, check=True)
        with tarfile.open(temporary) as archive:
            for name in ('Configs/.zshenv', 'Configs/.config/zsh/.zshenv',
                         'Configs/.local/bin/hyde-shell', 'Scripts/install.sh'):
                member = archive.getmember(name)
                content = archive.extractfile(member).read()
                if b'\r\n' in content:
                    raise ValueError(f'Windows line endings in {name}')
                if name.endswith(('hyde-shell', 'install.sh')) and not member.mode & 0o111:
                    raise ValueError(f'Missing executable permission: {name}')
        temporary.replace(destination)
        digest = hashlib.sha256(destination.read_bytes()).hexdigest()
        destination.with_suffix(destination.suffix + '.sha256').write_text(
            f'{digest}  {destination.name}\n', encoding='utf-8', newline='\n')
        print(f'HyDE revision: {REVISION}\nSHA256: {digest}\nArchive: {destination}')
    finally:
        temporary.unlink(missing_ok=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('repository', help='Local clone of the official HyDE repository')
    parser.add_argument('destination', help='Output .tar path')
    arguments = parser.parse_args()
    export(arguments.repository, arguments.destination)
