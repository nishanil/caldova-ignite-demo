package com.caldova.notifications;

import java.time.LocalDateTime;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class NotificationServiceTest {
    private final NotificationService service = new NotificationService();

    private NotificationRequest request(NotificationRequest.Event event) {
        return new NotificationRequest("SYN-BUSINESS-1", "demo@example.invalid",
                NotificationRequest.Channel.JMS, event);
    }

    @Test
    void schedulesEventDelayAndAppliesQuietHours() {
        NotificationService.ScheduledNotice reminder = service.schedule(
                request(NotificationRequest.Event.DOCUMENT_REMINDER), LocalDateTime.of(2020, 6, 1, 19, 0));
        assertEquals(LocalDateTime.of(2020, 6, 5, 8, 0), reminder.dueAt);
        assertTrue(service.due(LocalDateTime.of(2020, 6, 5, 7, 59)).isEmpty());
        assertEquals(1, service.due(reminder.dueAt).size());
        assertTrue(service.compose(reminder).contains("awaits supporting documents"));
    }

    @Test
    void composesRenewalAndRemovesDeliveredNoticeFromDueBatch() {
        NotificationService.ScheduledNotice notice = service.schedule(
                request(NotificationRequest.Event.POLICY_RENEWAL), LocalDateTime.of(2020, 6, 1, 9, 0));
        assertEquals(LocalDateTime.of(2020, 6, 8, 9, 0), notice.dueAt);
        assertTrue(service.compose(notice).contains("renewal terms"));
        assertTrue(notice.reference.startsWith("SYN-NOTICE-"));
        service.markDelivered(notice.reference);
        assertTrue(service.due(notice.dueAt).isEmpty());
    }

    @Test
    void rejectsRealRecipientsAndUnknownDeliveryReferences() {
        NotificationRequest invalid = request(NotificationRequest.Event.CLAIM_RECEIVED);
        invalid.recipient = "not-a-synthetic-recipient";
        assertThrows(IllegalArgumentException.class,
                () -> service.schedule(invalid, LocalDateTime.of(2020, 6, 1, 9, 0)));
        assertThrows(IllegalArgumentException.class, () -> service.markDelivered("SYN-MISSING"));
    }
}
