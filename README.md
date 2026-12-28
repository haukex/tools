Hauke's Tools
=============

A collection of small, mostly-general-purpose command-line utilities that I use in my daily software development work. Originally written for my own use, these tools might also be useful to other developers, particularly contributors to my open-source projects.

Dependencies
------------

- Bash, Perl ≥5.16, Python ≥3.11
- `sudo apt install curl git python-is-python3 python3-pip cpanminus liblocal-lib-perl libio-socket-ssl-perl perl-doc p7zip-full jq`

Many of these tools should also work on Windows in Git Bash, though they are less extensively tested there.

See also [my `.dotfiles` Readme](https://github.com/haukex/dotfiles/blob/main/README.md) as well as my [various notes on my development environment](https://github.com/haukex/toolshed/tree/main/notes).

Installation
------------

- `cpanm --installdeps "https://github.com/haukex/tools.git@main"` (use a specific tag instead of `main` if you like, here and in the next command)
  - Note that if these Perl dependencies fail to install, the following command will still install all of the scripts; some of the Perl scripts just won't work.
- `python -m pip install --upgrade --upgrade-strategy=eager --user --break-system-packages "haukex-tools@git+https://github.com/haukex/tools.git@main"` (outside of a venv)
- Optional: see the notes in [`cliptextonly.sh`](./scripts/cliptextonly.sh), [`shrink`](./scripts/shrink), and [`gnome-terminal-theme-switch`](./scripts/gnome-terminal-theme-switch) on how to set those up.


Author, Copyright, and License
------------------------------

Copyright (c) 2011-2026 Hauke Daempfling <haukex@zero-g.net>, partially developed
at the Leibniz Institute of Freshwater Ecology and Inland Fisheries (IGB),
Berlin, Germany, <https://www.igb-berlin.de/>

This project is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This project is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this project. If not, see <https://www.gnu.org/licenses/>.
