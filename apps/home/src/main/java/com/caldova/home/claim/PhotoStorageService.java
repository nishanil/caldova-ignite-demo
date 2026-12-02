package com.caldova.home.claim;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Locale;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.core.io.UrlResource;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

@Service
public class PhotoStorageService {

    private static final int MAX_PHOTOS = 5;
    private static final long MAX_PHOTO_BYTES = 10L * 1024L * 1024L;
    private static final long MAX_TOTAL_BYTES = 30L * 1024L * 1024L;

    private final Path root;

    public PhotoStorageService(@Value("${caldova.photos.root}") String root) {
        this.root = Path.of(root).toAbsolutePath().normalize();
    }

    public List<StoredPhoto> store(String submissionId, List<MultipartFile> files) {
        if (files == null || files.isEmpty() || files.stream().allMatch(MultipartFile::isEmpty)) {
            throw new PhotoValidationException("At least one photo is required.");
        }
        if (files.size() > MAX_PHOTOS) {
            throw new PhotoValidationException("A maximum of five photos is allowed.");
        }

        long totalBytes = files.stream().mapToLong(MultipartFile::getSize).sum();
        if (totalBytes > MAX_TOTAL_BYTES) {
            throw new PhotoValidationException("The combined photo size cannot exceed 30 MB.");
        }

        Path submissionDirectory = root.resolve("submissions").resolve(submissionId).normalize();
        ensureContained(submissionDirectory);

        try {
            Files.createDirectories(submissionDirectory);
            List<StoredPhoto> storedPhotos = new ArrayList<>();
            for (MultipartFile file : files) {
                if (file.isEmpty()) {
                    continue;
                }
                storedPhotos.add(storeOne(submissionDirectory, submissionId, file));
            }
            return storedPhotos;
        } catch (IOException | RuntimeException exception) {
            deleteSubmission(submissionId);
            if (exception instanceof PhotoValidationException) {
                throw (PhotoValidationException) exception;
            }
            throw new PhotoStorageException("Unable to store the uploaded photos.", exception);
        }
    }

    public Resource load(StoredPhoto photo) {
        Path path = root.resolve(photo.getStoragePath()).normalize();
        ensureContained(path);
        try {
            Path realRoot = root.toRealPath();
            Path realPath = path.toRealPath();
            if (!realPath.startsWith(realRoot) || !Files.isRegularFile(realPath)) {
                throw new PhotoStorageException("The requested photo is not available.");
            }
            return new UrlResource(realPath.toUri());
        } catch (IOException exception) {
            throw new PhotoStorageException("The requested photo is not available.", exception);
        }
    }

    public void deleteSubmission(String submissionId) {
        Path directory = root.resolve("submissions").resolve(submissionId).normalize();
        ensureContained(directory);
        if (!Files.exists(directory)) {
            return;
        }

        try (var paths = Files.walk(directory)) {
            paths.sorted(Comparator.reverseOrder()).forEach(path -> {
                try {
                    Files.deleteIfExists(path);
                } catch (IOException exception) {
                    throw new PhotoStorageException("Unable to clean up uploaded photos.", exception);
                }
            });
        } catch (IOException exception) {
            throw new PhotoStorageException("Unable to clean up uploaded photos.", exception);
        }
    }

    public Path getRoot() {
        return root;
    }

    private StoredPhoto storeOne(
        Path submissionDirectory,
        String submissionId,
        MultipartFile file
    ) throws IOException {
        if (file.getSize() <= 0 || file.getSize() > MAX_PHOTO_BYTES) {
            throw new PhotoValidationException("Each photo must be between 1 byte and 10 MB.");
        }

        PhotoType type = detectType(file);
        String diskName = UUID.randomUUID() + type.extension;
        Path target = submissionDirectory.resolve(diskName).normalize();
        ensureContained(target);

        try (InputStream input = file.getInputStream()) {
            Files.copy(input, target, java.nio.file.StandardCopyOption.REPLACE_EXISTING);
        }

        String displayName = sanitizeDisplayName(file.getOriginalFilename(), type.extension);
        String relativePath = "submissions/" + submissionId + "/" + diskName;
        return new StoredPhoto(0, displayName, relativePath, type.contentType, file.getSize());
    }

    private PhotoType detectType(MultipartFile file) throws IOException {
        byte[] header = new byte[8];
        int bytesRead;
        try (InputStream input = file.getInputStream()) {
            bytesRead = input.read(header);
        }

        if (bytesRead >= 3
            && (header[0] & 0xff) == 0xff
            && (header[1] & 0xff) == 0xd8
            && (header[2] & 0xff) == 0xff) {
            return PhotoType.JPEG;
        }

        byte[] png = {(byte) 0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a};
        if (bytesRead >= png.length) {
            boolean matches = true;
            for (int i = 0; i < png.length; i++) {
                matches &= header[i] == png[i];
            }
            if (matches) {
                return PhotoType.PNG;
            }
        }

        throw new PhotoValidationException("Only valid JPEG and PNG photos are allowed.");
    }

    private String sanitizeDisplayName(String originalName, String extension) {
        if (originalName == null || originalName.isBlank()) {
            return "claim-photo" + extension;
        }
        String baseName = Path.of(originalName).getFileName().toString();
        String sanitized = baseName.replaceAll("[^A-Za-z0-9._ -]", "_");
        return sanitized.length() > 120 ? sanitized.substring(0, 120) : sanitized;
    }

    private void ensureContained(Path path) {
        if (!path.startsWith(root)) {
            throw new PhotoStorageException("The photo path is outside the configured storage root.");
        }
    }

    private enum PhotoType {
        JPEG("image/jpeg", ".jpg"),
        PNG("image/png", ".png");

        private final String contentType;
        private final String extension;

        PhotoType(String contentType, String extension) {
            this.contentType = contentType;
            this.extension = extension;
        }
    }
}
