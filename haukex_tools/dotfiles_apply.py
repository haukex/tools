#!/usr/bin/env python
"""Script to install Hauke's .dotfiles.

This script is intended for use only by https://github.com/haukex/dotfiles/
but it is hosted here because this project provides the Python linter settings.

Author, Copyright, and License
------------------------------
Copyright (c) 2023-2026 Hauke Daempfling (haukex@zero-g.net)

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program. If not, see https://www.gnu.org/licenses/
"""
import os
import re
import sys
import argparse
import subprocess
from pathlib import Path
from difflib import unified_diff
from typing import Optional, NamedTuple
from collections.abc import Callable, Sequence, Generator, Iterable
from igbpyutils.file import replace_link, replacer, NamedTempFileDeleteLater
import igbpyutils.error
from termcolor import colored, cprint

# spell: ignore cprint COMSPEC lineterm mergetool tofile vimrc winmerge

IS_WIN = sys.platform.startswith('win32') or sys.platform.startswith('cygwin')

FilterType = Callable[ [Sequence[str]], Generator[str, None, None] ]

def git_conf_copy_filter(lines :Iterable[str]) -> Generator[str, None, None]:
    assert IS_WIN
    yield from ( ln[2:] if ln.startswith('#w') else ln for ln in lines )
_git_conf_cred_re = re.compile(r'''^\s*(helper\s*=|credentialStore\s*=\s*gpg\s*$)''', re.IGNORECASE)
_git_conf_cred_win_re = re.compile(r'''^\s*helper\s*=\s*manager\s*$''', re.IGNORECASE)
_git_conf_safe_re = re.compile(r'''^\s*directory\s*=''', re.IGNORECASE)
def git_conf_diff_filter(lines :Sequence[str]) -> Generator[str, None, None]:
    insect = None
    # figure out if we can drop the entire [safe] section
    drop_safe = True
    for ln in lines:
        if ln.strip().startswith('['):
            insect = ln.strip().lower()
        elif insect == '[safe]' and not _git_conf_safe_re.match(ln):
            drop_safe = False
    insect = None  # don't keep state from the previous loop
    for ln in lines:
        if ln.strip().startswith('['):
            insect = ln.strip().lower()
        if insect == '[credential]' and _git_conf_cred_re.match(ln) and not (IS_WIN and _git_conf_cred_win_re.match(ln)):
            continue
        if insect == '[safe]' and (drop_safe or _git_conf_safe_re.match(ln)):
            continue
        yield ln

_win_profile_diff_re = re.compile(r'^\s*(?:export\s+PATH=|ssh-add\b|$)')
def win_profile_diff_file(lines :Iterable[str]) -> Generator[str, None, None]:
    assert IS_WIN
    yield from ( ln for ln in lines if not _win_profile_diff_re.search(ln) )

def null_filter(lines :Iterable[str]) -> Generator[str, None, None]:
    yield from lines

class FileEntry(NamedTuple):
    src :str
    dst :Optional[str] = None
    #TODO Later: perhaps a "clobber_ok" flag? (e.g. git_mysync.py)
    # NOTE "copy filter" is a bit of a misnomer, it's a filter that's *always* applied to the source...
    copy_filter :FilterType = null_filter
    diff_filter :FilterType = null_filter

the_files = (  # Common files
    FileEntry(src='.bash_aliases'),
    FileEntry(src='.vimrc'),
    # git_mysync.py no longer lives in dotfiles repo, it lives in this one
    #FileEntry(src='git_mysync.py', dst='~/bin/git_mysync.py'),  #TODO: set exec bit on Linux
) + ((  # Windows / Cygwin
    FileEntry(src='win_git_bash.profile', dst='.profile', diff_filter=win_profile_diff_file),
    FileEntry(src='win.bash_profile', dst='.bash_profile'),
    FileEntry(src='win.bashrc', dst='.bashrc'),
    FileEntry(src='.gitconfig', dst='~/AppData/Local/Programs/Git/etc/gitconfig',
              copy_filter=git_conf_copy_filter, diff_filter=git_conf_diff_filter),
) if IS_WIN else (  # assume Linux
    #TODO: in DevPod, .gitconfig is already "\n[credential]\n        helper = ...\n" - can we merge that in?
    FileEntry(src='.gitconfig', copy_filter=null_filter, diff_filter=git_conf_diff_filter),
    # spell: ignore perlcriticrc perltidyrc screenrc
    FileEntry(src='.perlcriticrc'),
    FileEntry(src='.perltidyrc'),
    FileEntry(src='.screenrc'),
    #TODO: create directories (the following and ~/bin)
    FileEntry(src='config_git_ignore', dst='~/.config/git/ignore'),
))

class UserOpts(NamedTuple):
    src_path :Path
    quiet :bool
    copy_not_link :bool
    dry_run :bool
    diff_no_filter :bool
    ask_clobber :bool
    ask_merge :bool

def link_or_copy(src :Path, dst :Path, *, copy_filter :FilterType, opts :UserOpts, are_identical :bool=False) -> None:
    if IS_WIN or opts.copy_not_link or copy_filter is not null_filter:
        if are_identical:
            if not opts.quiet:
                print("Files are 100% identical, don't need to copy")
        else:
            if not opts.quiet:
                print(f"Copying {src} => {dst}")
            if not opts.dry_run:
                with src.open(encoding='UTF-8') as ifh:
                    contents = ''.join( ln for ln in copy_filter(list(ifh)) )
                if dst.exists():
                    with replacer(dst, encoding='UTF-8') as (_, ofh):
                        ofh.write(contents)
                else:
                    with dst.open('w', encoding='UTF-8') as ofh:
                        ofh.write(contents)
    else:
        if not opts.quiet:
            print(f"{'Files are 100% identical, linking' if are_identical else 'Linking'} {src} => {dst}")
        if not opts.dry_run:
            replace_link(src, dst)  # "link pointing to src named dst"

def print_diff(diff :Iterable[str]) -> None:
    #TODO Later: Could sync with https://github.com/haukex/my-py-template/blob/main/apply.py
    for line in diff:
        if line.startswith('+') and not line.startswith('+++'):
            cprint(line, 'green')
        elif line.startswith('-') and not line.startswith('---'):
            cprint(line, 'red')
        elif line.startswith('@@'):
            cprint(line, 'cyan')
        else:
            print(line)

def proc_files(files :Iterable[FileEntry], *, opts :UserOpts) -> None:
    for fe in files:
        dst_n = fe.dst if fe.dst else fe.src
        src_p = opts.src_path.joinpath(fe.src)
        dst_p = Path(dst_n).expanduser()
        if not dst_p.is_absolute():
            dst_p = Path.home().joinpath(dst_p)
        cprint(f"# {src_p} => {dst_p} ", 'black', 'on_cyan', end='' if opts.quiet else '\n')
        with src_p.open(encoding='UTF-8') as fh:
            src_data = fh.read()
        try:
            with dst_p.open(encoding='UTF-8') as fh:
                dst_data = fh.read()
        except FileNotFoundError:
            if not opts.quiet:
                print("Destination doesn't exist")
            link_or_copy(src_p, dst_p, copy_filter=fe.copy_filter, are_identical=False, opts=opts)
            if opts.quiet:
                print("\r"+colored(f"# {src_p} => {dst_p} - OK ", 'green'))
            continue
        if src_data == dst_data:  # files are 100% identical
            link_or_copy(src_p, dst_p, copy_filter=fe.copy_filter, are_identical=True, opts=opts)
            if opts.quiet:
                print("\r"+colored(f"# {src_p} => {dst_p} - OK ", 'green'))
            continue
        # else:  # files are NOT 100% identical
        src_lns = list(fe.copy_filter(src_data.splitlines()))
        dst_lns = dst_data.splitlines()
        if src_lns == dst_lns:
            if opts.quiet:
                print("\r"+colored(f"# {src_p} => {dst_p} - OK ", 'green'))
            else:
                print("Raw files differ, but are identical after applying filter")
            continue
        # Note we show diff in this order so it represents what would be done to the dest file on clobber
        diff = list(unified_diff(
            list(fe.diff_filter(dst_lns)),
            list(fe.diff_filter(src_lns)),
            #TODO Later: in the following output, some filenames include ~, prefix doesn't make sense
            fromfile='local/'+dst_n, tofile='dotfiles/'+fe.src, lineterm=''))
        if diff:  # there are differences even with filters applied
            if opts.quiet:
                print("\r"+colored(f"# {src_p} => {dst_p} ", 'black', 'on_yellow'))
            print_diff(diff)
        else:  # there are no differences after applying filters
            if opts.quiet:
                if opts.diff_no_filter:
                    print("\r"+colored(f"# {src_p} => {dst_p} - OK ", 'black', 'on_green'))
                else:
                    print("\r"+colored(f"# {src_p} => {dst_p} - ", 'yellow')+colored('OK ', 'green'))
            elif not opts.diff_no_filter:
                print("Files differ, but not significantly")
            if opts.diff_no_filter:
                if not opts.quiet:
                    print("Files differ, but not significantly - diff without filters:")
                print_diff(unified_diff(dst_lns, src_lns,
                    fromfile='local/'+dst_n, tofile='dotfiles/'+fe.src, lineterm=''))
        if opts.ask_clobber:
            if input('Clobber destination file? [yN] ').lower().startswith('y'):
                link_or_copy(src_p, dst_p, copy_filter=fe.copy_filter, are_identical=False, opts=opts)
        elif opts.ask_merge:
            with NamedTempFileDeleteLater('w', dir=dst_p.parent, prefix=dst_p.name+"_SKEL.tmp", encoding='UTF-8') as tf:
                for ln in src_lns:
                    print(ln, file=tf)
                tf.close()
                subprocess.run(
                    [os.environ['COMSPEC'], '/c', f"start /wait winmerge {tf.name} {dst_p}"]
                    if IS_WIN else ['meld', tf.name, str(dst_p)], check=False )

def main() -> None:
    igbpyutils.error.init_handlers()
    parser = argparse.ArgumentParser(description="Hauke's Skel Setup Tool")
    parser.add_argument('-v', '--verbose', help="be more verbose", action="store_true")
    parser.add_argument('-c', '--copy', help="copy instead of hard link", action="store_true")
    parser.add_argument('-n', '--dry-run', help="don't actually do any operations", action="store_true")
    parser.add_argument('-d', '--diff', help="show diff without filter", action="store_true")
    parser.add_argument('-i', '--interactive', help="prompt whether to clobber changes (implies -d)", action="store_true")
    parser.add_argument('-m', '--mergetool', help="run merge tool (Meld or WinMerge)", action="store_true")
    parser.add_argument('src_path', help="Source Path", type=Path)
    args = parser.parse_args()
    if args.interactive and args.mergetool:
        parser.error("Can't use -i (interactive) and -m (mergetool) together")
    proc_files(the_files, opts=UserOpts(src_path=args.src_path, quiet=not args.verbose, copy_not_link=args.copy, dry_run=args.dry_run,
        diff_no_filter=args.diff or args.interactive, ask_clobber=args.interactive, ask_merge=args.mergetool ) )
    if args.dry_run:
        cprint('*** REMINDER: This was a dry-run! ***', attrs=['bold'])
    parser.exit(0)

if __name__ == '__main__':
    main()
