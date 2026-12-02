package com.caldova.loss;

import java.io.IOException;
import java.io.InputStream;
import java.math.BigDecimal;
import java.time.YearMonth;
import java.util.ArrayList;
import java.util.List;
import javax.xml.parsers.DocumentBuilderFactory;
import javax.xml.parsers.ParserConfigurationException;
import org.springframework.stereotype.Component;
import org.w3c.dom.Document;
import org.w3c.dom.Element;
import org.w3c.dom.NodeList;
import org.xml.sax.SAXException;

@Component
public class LegacyXmlLedgerImporter {
    public List<LossLedgerEntry> importLedger(InputStream input)
            throws ParserConfigurationException, IOException, SAXException {
        // Intentional educational debt: no DTD/external-entity hardening or input-size limit.
        Document document = DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(input);
        if (!"lossLedger".equals(document.getDocumentElement().getTagName())) {
            throw new IllegalArgumentException("Expected lossLedger root element");
        }
        List<LossLedgerEntry> entries = new ArrayList<>();
        NodeList rows = document.getDocumentElement().getElementsByTagName("entry");
        for (int i = 0; i < rows.getLength(); i++) {
            Element row = (Element) rows.item(i);
            entries.add(new LossLedgerEntry(row.getAttribute("product"),
                    YearMonth.parse(row.getAttribute("period")),
                    new BigDecimal(row.getAttribute("paid")),
                    new BigDecimal(row.getAttribute("reserve")),
                    new BigDecimal(row.getAttribute("earnedPremium"))));
        }
        if (entries.isEmpty()) {
            throw new IllegalArgumentException("Loss ledger has no entries");
        }
        return entries;
    }
}
