package com.caldova.home.claim;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.springframework.mock.web.MockMultipartFile;

class PhotoStorageServiceTest {

    @TempDir
    Path tempDirectory;

    @Test
    void storesAValidJpegUsingAnOpaqueDiskName() throws Exception {
        PhotoStorageService service = new PhotoStorageService(tempDirectory.toString());
        MockMultipartFile jpeg = new MockMultipartFile(
            "photos",
            "../../home-roof.jpg",
            "image/jpeg",
            new byte[] {(byte) 0xff, (byte) 0xd8, (byte) 0xff, 0x01}
        );

        List<StoredPhoto> photos = service.store("submission-1", List.of(jpeg));

        assertThat(photos).hasSize(1);
        assertThat(photos.get(0).getFileName()).isEqualTo("home-roof.jpg");
        assertThat(photos.get(0).getStoragePath())
            .startsWith("submissions/submission-1/")
            .doesNotContain("..");
        assertThat(Files.exists(tempDirectory.resolve(photos.get(0).getStoragePath()))).isTrue();
    }

    @Test
    void rejectsAFileWhoseBytesDoNotMatchAnAllowedImage() {
        PhotoStorageService service = new PhotoStorageService(tempDirectory.toString());
        MockMultipartFile fake = new MockMultipartFile(
            "photos",
            "not-really-a-photo.jpg",
            "image/jpeg",
            "<html>not an image</html>".getBytes()
        );

        assertThatThrownBy(() -> service.store("submission-2", List.of(fake)))
            .isInstanceOf(PhotoValidationException.class)
            .hasMessageContaining("JPEG and PNG");
    }
}
