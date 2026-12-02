package com.caldova.loss;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.List;
import javax.xml.parsers.ParserConfigurationException;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.xml.sax.SAXException;

@RestController
@RequestMapping("/legacy/loss")
public class LossReportController {
    private final LegacyXmlLedgerImporter importer;
    private final LossAnalyticsService analytics;

    public LossReportController(LegacyXmlLedgerImporter importer, LossAnalyticsService analytics) {
        this.importer = importer;
        this.analytics = analytics;
    }

    @PostMapping(value = "/summary", consumes = "application/xml")
    public List<LossAnalyticsService.LossSummary> summarize(@RequestBody String ledger)
            throws IOException, SAXException, ParserConfigurationException {
        return analytics.summarize(importer.importLedger(
                new ByteArrayInputStream(ledger.getBytes(StandardCharsets.UTF_8))));
    }

    @PostMapping(value = "/workbook", consumes = "application/xml",
            produces = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")
    public byte[] workbook(@RequestBody String ledger)
            throws IOException, SAXException, ParserConfigurationException {
        return analytics.exportWorkbook(importer.importLedger(
                new ByteArrayInputStream(ledger.getBytes(StandardCharsets.UTF_8))));
    }
}
