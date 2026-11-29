import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:server_express/components/icon_tile.dart';

enum FileKind {
  directory(Icons.folder_rounded, Color(0xFFAC690E)),
  image(
    Icons.image_rounded,
    Color(0xFF257A5B),
    'jpg jpeg png gif webp svg heic heif bmp tif tiff avif ico',
  ),
  pdf(Icons.picture_as_pdf_rounded, Color(0xFFC04444), 'pdf'),
  document(Icons.article_rounded, Color(0xFF345EAD), 'doc docx odt rtf pages epub'),
  text(Icons.notes_rounded, Color(0xFF4C6C8D), 'txt md markdown log'),
  spreadsheet(Icons.table_chart_rounded, Color(0xFF19764F), 'csv tsv xls xlsx ods numbers'),
  presentation(Icons.slideshow_rounded, Color(0xFFB85926), 'ppt pptx odp key'),
  audio(Icons.music_note_rounded, Color(0xFF9B467A), 'mp3 wav flac m4a aac ogg opus aiff'),
  video(Icons.movie_rounded, Color(0xFF714AB1), 'mp4 mkv mov avi webm m4v mpeg mpg'),
  archive(Icons.folder_zip_rounded, Color(0xFF926027), 'zip tar gz bz2 rar xz 7z tgz zst'),
  code(
    Icons.code_rounded,
    Color(0xFF146F89),
    'html htm css scss sass less js jsx ts tsx vue dart go py sh bash zsh fish bat cmd ps1 kt kts swift rs c h cpp cc hpp cxx java cs rb php gradle',
  ),
  config(
    Icons.tune_rounded,
    Color(0xFF545EA4),
    'json xml yaml yml ini conf config cfg env toml properties',
  ),
  database(Icons.storage_rounded, Color(0xFF336D76), 'sqlite sqlite3 db sql'),
  other(Icons.insert_drive_file_outlined, Color(0xFF61747C));

  const FileKind(this.icon, this.color, [this.extensions = '']);
  final String extensions;
  final IconData icon;
  final Color color;

  static final _byExtension = {
    for (final kind in values)
      if (kind.extensions.isNotEmpty)
        for (final ext in kind.extensions.split(' ')) '.$ext': kind,
  };

  static FileKind resolve(String name, {required bool isDirectory}) {
    if (isDirectory) return directory;
    final lower = name.toLowerCase();
    if (lower.startsWith('.env.') ||
        const {
          '.env',
          '.gitignore',
          '.gitattributes',
          '.editorconfig',
          '.npmrc',
          '.bashrc',
          '.zshrc',
        }.contains(lower)) {
      return config;
    }
    if (lower == 'dockerfile' || lower == 'makefile') return code;
    if (lower == 'readme' || lower == 'license') return text;
    return _byExtension[p.extension(lower)] ?? other;
  }
}

class FileTypeIcon extends StatelessWidget {
  const FileTypeIcon({super.key, required this.name, required this.isDirectory});
  final String name;
  final bool isDirectory;

  @override
  Widget build(BuildContext context) {
    final kind = FileKind.resolve(name, isDirectory: isDirectory);
    return IconTile(kind.icon, kind.color);
  }
}
