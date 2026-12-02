package com.caldova.notifications;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication
@EnableScheduling
public class ClaimsNotificationsApplication {
    public static void main(String[] args) {
        SpringApplication.run(ClaimsNotificationsApplication.class, args);
    }
}
