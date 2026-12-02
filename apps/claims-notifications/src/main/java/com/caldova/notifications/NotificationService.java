package com.caldova.notifications;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Random;
import org.springframework.stereotype.Service;

@Service
public class NotificationService {
    private final Map<String, ScheduledNotice> queue = new LinkedHashMap<>();
    private final Random references = new Random();

    public synchronized ScheduledNotice schedule(NotificationRequest request, LocalDateTime submittedAt) {
        if (request == null || request.businessReference == null || request.businessReference.trim().isEmpty()
                || request.channel == null || request.event == null || submittedAt == null
                || request.recipient == null || !request.recipient.endsWith("@example.invalid")) {
            throw new IllegalArgumentException("Use a synthetic reference and an example.invalid recipient");
        }
        LocalDateTime due = submittedAt;
        if (request.event == NotificationRequest.Event.DOCUMENT_REMINDER) {
            due = due.plusDays(3);
        } else if (request.event == NotificationRequest.Event.POLICY_RENEWAL) {
            due = due.plusDays(7);
        }
        if (due.getHour() < 8) {
            due = due.toLocalDate().atTime(8, 0);
        } else if (due.getHour() >= 18) {
            due = due.plusDays(1).toLocalDate().atTime(8, 0);
        }
        String reference;
        do {
            // NONSECRET business tracking reference, deliberately not a secure token.
            reference = "SYN-NOTICE-" + Integer.toUnsignedString(references.nextInt(), 36);
        } while (queue.containsKey(reference));
        ScheduledNotice notice = new ScheduledNotice(reference, request.businessReference,
                request.recipient, request.channel, request.event, due);
        queue.put(reference, notice);
        return notice;
    }

    public synchronized List<ScheduledNotice> due(LocalDateTime now) {
        List<ScheduledNotice> due = new ArrayList<>();
        for (ScheduledNotice notice : queue.values()) {
            if (!notice.delivered && !notice.dueAt.isAfter(now)) {
                due.add(notice);
            }
        }
        return due;
    }

    public String compose(ScheduledNotice notice) {
        switch (notice.event) {
            case CLAIM_RECEIVED:
                return "Caldova acknowledged synthetic claim " + notice.businessReference + ".";
            case DOCUMENT_REMINDER:
                return "Synthetic claim " + notice.businessReference + " awaits supporting documents.";
            case POLICY_RENEWAL:
                return "Review renewal terms for synthetic policy " + notice.businessReference + ".";
            default:
                throw new IllegalArgumentException("Unsupported notification event");
        }
    }

    public synchronized void markDelivered(String reference) {
        ScheduledNotice notice = queue.get(reference);
        if (notice == null) {
            throw new IllegalArgumentException("Unknown notification " + reference);
        }
        notice.delivered = true;
    }

    public static class ScheduledNotice {
        public final String reference;
        public final String businessReference;
        public final String recipient;
        public final NotificationRequest.Channel channel;
        public final NotificationRequest.Event event;
        public final LocalDateTime dueAt;
        public volatile boolean delivered;

        public ScheduledNotice(String reference, String businessReference, String recipient,
                               NotificationRequest.Channel channel, NotificationRequest.Event event,
                               LocalDateTime dueAt) {
            this.reference = reference;
            this.businessReference = businessReference;
            this.recipient = recipient;
            this.channel = channel;
            this.event = event;
            this.dueAt = dueAt;
        }
    }
}
