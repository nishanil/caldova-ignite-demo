package com.caldova.notifications;

public class NotificationRequest {
    public enum Channel { EMAIL, JMS }
    public enum Event { CLAIM_RECEIVED, DOCUMENT_REMINDER, POLICY_RENEWAL }

    public String businessReference;
    public String recipient;
    public Channel channel;
    public Event event;

    public NotificationRequest() {
    }

    public NotificationRequest(String businessReference, String recipient, Channel channel, Event event) {
        this.businessReference = businessReference;
        this.recipient = recipient;
        this.channel = channel;
        this.event = event;
    }
}
