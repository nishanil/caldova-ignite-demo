package com.caldova.loss;

import java.io.ByteArrayInputStream;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.time.YearMonth;
import java.util.Collections;
import java.util.List;
import org.apache.poi.xssf.usermodel.XSSFWorkbook;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class LossAnalyticsServiceTest {
    private final LegacyXmlLedgerImporter importer = new LegacyXmlLedgerImporter();
    private final LossAnalyticsService analytics = new LossAnalyticsService("./legacy-data/reports");
    private final String ledger = "<lossLedger>"
            + "<entry product=\"SYN-AUTO\" period=\"2020-06\" paid=\"100\" reserve=\"50\" earnedPremium=\"500\"/>"
            + "<entry product=\"SYN-AUTO\" period=\"2020-06\" paid=\"200\" reserve=\"50\" earnedPremium=\"500\"/>"
            + "<entry product=\"SYN-HOME\" period=\"2020-06\" paid=\"40\" reserve=\"10\" earnedPremium=\"200\"/>"
            + "</lossLedger>";

    private List<LossLedgerEntry> entries() throws Exception {
        return importer.importLedger(new ByteArrayInputStream(ledger.getBytes(StandardCharsets.UTF_8)));
    }

    @Test
    void importsLedgerAndAggregatesIncurredLossByProductAndMonth() throws Exception {
        List<LossAnalyticsService.LossSummary> summary = analytics.summarize(entries());
        assertEquals(2, summary.size());
        assertEquals("SYN-AUTO", summary.get(0).product);
        assertEquals(new BigDecimal("400"), summary.get(0).incurredLoss);
        assertEquals(new BigDecimal("0.4000"), summary.get(0).lossRatio);
        assertEquals(new BigDecimal("0.2500"), summary.get(1).lossRatio);
    }

    @Test
    void exportsRealWorkbookWithExpectedRowsAndNumericRatio() throws Exception {
        byte[] exported = analytics.exportWorkbook(entries());
        try (XSSFWorkbook workbook = new XSSFWorkbook(new ByteArrayInputStream(exported))) {
            assertEquals("Loss ratios", workbook.getSheetAt(0).getSheetName());
            assertEquals(2, workbook.getSheetAt(0).getLastRowNum());
            assertEquals("Earned premium", workbook.getSheetAt(0).getRow(0).getCell(4).getStringCellValue());
            assertEquals(0.4, workbook.getSheetAt(0).getRow(1).getCell(5).getNumericCellValue(), 0.00001);
        }
    }

    @Test
    void rejectsZeroPremiumAndWrongXmlRoot() {
        assertThrows(IllegalArgumentException.class, () -> analytics.summarize(Collections.singletonList(
                new LossLedgerEntry("SYN-AUTO", YearMonth.of(2020, 6),
                        BigDecimal.ONE, BigDecimal.ZERO, BigDecimal.ZERO))));
        assertThrows(IllegalArgumentException.class, () -> importer.importLedger(
                new ByteArrayInputStream("<other/>".getBytes(StandardCharsets.UTF_8))));
    }
}
