package com.caldova.home.access;

public class InvalidHandoffException extends RuntimeException {

    public InvalidHandoffException(String message) {
        super(message);
    }

    public InvalidHandoffException(String message, Throwable cause) {
        super(message, cause);
    }
}
