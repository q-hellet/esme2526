/// Stub pour le rendu PDF → image (plateformes sans dart:io, ex. web).
Future<String?> renderPdfFirstPageToTempImage(String pdfPath) async => null;

/// Stub : retourne le chemin tel quel (pas de copie sur web).
Future<String?> copyFileToAppTemp(String sourcePath) async => sourcePath;

/// Stub : pas d'écriture de fichier sur web.
Future<String?> writePdfBytesToTemp(List<int> bytes) async => null;
