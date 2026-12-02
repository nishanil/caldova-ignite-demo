package com.caldova.home.claim;

import java.io.Serializable;

public class StoredPhoto implements Serializable {

    private static final long serialVersionUID = 1L;

    private final long photoId;
    private final String fileName;
    private final String storagePath;
    private final String contentType;
    private final long sizeBytes;

    public StoredPhoto(long photoId, String fileName, String storagePath, String contentType, long sizeBytes) {
        this.photoId = photoId;
        this.fileName = fileName;
        this.storagePath = storagePath;
        this.contentType = contentType;
        this.sizeBytes = sizeBytes;
    }

    public long getPhotoId() {
        return photoId;
    }

    public String getFileName() {
        return fileName;
    }

    public String getStoragePath() {
        return storagePath;
    }

    public String getContentType() {
        return contentType;
    }

    public long getSizeBytes() {
        return sizeBytes;
    }
}
