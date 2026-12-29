rockspec_format = "3.0"
package = "winlua-hello"
version = "0.1-1"
source = {url = "file://."}
dependencies = {"lua >= 5.5"}
build = {type = "builtin", modules = {hello = "hello.c"}}
