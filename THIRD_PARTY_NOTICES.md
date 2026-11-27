# Third-party notices

Project-authored files in this repository are licensed under Apache-2.0; see
[`LICENSE`](LICENSE). That license does not replace licenses for third-party
software included in the container image. Distribute this notice and the
relevant license texts with the image.

## PostgreSQL

The PostgreSQL server is provided by the official PostgreSQL base image and is
licensed under the PostgreSQL License. The license requires preserving the
copyright notice and license terms in copies of the software.

Copyright © 1996–2026 The PostgreSQL Global Development Group
Portions Copyright © 1994 The Regents of the University of California

Permission to use, copy, modify, and distribute this software and its
documentation for any purpose, without fee, and without a written agreement is
hereby granted, provided that the above copyright notice and this paragraph
and the following two paragraphs appear in all copies.

IN NO EVENT SHALL THE UNIVERSITY OF CALIFORNIA BE LIABLE TO ANY PARTY FOR
DIRECT, INDIRECT, SPECIAL, INCIDENTAL, OR CONSEQUENTIAL DAMAGES, INCLUDING
LOST PROFITS, ARISING OUT OF THE USE OF THIS SOFTWARE AND ITS DOCUMENTATION,
EVEN IF THE UNIVERSITY OF CALIFORNIA HAS BEEN ADVISED OF THE POSSIBILITY OF
SUCH DAMAGE.

THE UNIVERSITY OF CALIFORNIA SPECIFICALLY DISCLAIMS ANY WARRANTIES, INCLUDING,
BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
A PARTICULAR PURPOSE. THE SOFTWARE PROVIDED HEREUNDER IS ON AN "AS IS" BASIS,
AND THE UNIVERSITY OF CALIFORNIA HAS NO OBLIGATIONS TO PROVIDE MAINTENANCE,
SUPPORT, UPDATES, ENHANCEMENTS, OR MODIFICATIONS.

Official license: <https://www.postgresql.org/about/licence/>.

## PostgreSQL Docker Official Image

The upstream image packaging scripts are maintained in
[`docker-library/postgres`](https://github.com/docker-library/postgres) and
licensed under the MIT License. Copyright (c) 2014, Docker PostgreSQL Authors
(see the upstream `AUTHORS` file). The upstream license requires including its
copyright and permission notice in copies or substantial portions of that
packaging code. The image also contains operating-system packages with their
own licenses; consult the package copyright files and image provenance for the
specific built image.

MIT License

Copyright (c) 2014, Docker PostgreSQL Authors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

## WAL-G

WAL-G is built from the [`wal-g/wal-g`](https://github.com/wal-g/wal-g)
`v3.0.0` source tag. Its main project license is Apache-2.0; a copy is included
in [`LICENSE`](LICENSE), and the source project's license file is included in
the image as `WAL-G-LICENSE.md`.

WAL-G documents its optional LZO decompressor as GPL-3.0-or-later. The upstream
v3.0.0 release workflow enables LZO for its prebuilt binaries, so this Dockerfile
builds WAL-G from source without setting `USE_LZO`. The LZO-only feature is not
included in this image. The GPL license text is therefore not included as an
applicable component license.

WAL-G upstream license information: <https://github.com/wal-g/wal-g>.
