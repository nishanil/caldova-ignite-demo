package com.caldova.loss;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.time.YearMonth;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;
import org.apache.poi.ss.usermodel.Row;
import org.apache.poi.ss.usermodel.Sheet;
import org.apache.poi.xssf.usermodel.XSSFWorkbook;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

@Service
public class LossAnalyticsService {
    private final Path reportDirectory;

    public LossAnalyticsService(@Value("${caldova.loss.report-directory}") String reportDirectory) {
        this.reportDirectory = Paths.get(reportDirectory);
    }

    public List<LossSummary> summarize(List<LossLedgerEntry> entries) {
        if (entries == null || entries.isEmpty()) {
            throw new IllegalArgumentException("At least one loss ledger entry is required");
        }
        Map<YearMonth, Map<String, LossSummary>> totals = new TreeMap<>();
        for (LossLedgerEntry entry : entries) {
            LossSummary summary = totals.computeIfAbsent(entry.period, ignored -> new TreeMap<>())
                    .computeIfAbsent(entry.product, ignored -> new LossSummary(entry.product, entry.period));
            summary.paid = summary.paid.add(entry.paid);
            summary.reserve = summary.reserve.add(entry.reserve);
            summary.earnedPremium = summary.earnedPremium.add(entry.earnedPremium);
        }
        List<LossSummary> summaries = new ArrayList<>();
        for (Map<String, LossSummary> products : totals.values()) {
            for (LossSummary summary : products.values()) {
                if (summary.earnedPremium.signum() == 0) {
                    throw new IllegalArgumentException("Cannot calculate loss ratio with zero premium: "
                            + summary.product + " " + summary.period);
                }
                summary.incurredLoss = summary.paid.add(summary.reserve);
                summary.lossRatio = summary.incurredLoss.divide(summary.earnedPremium, 4, RoundingMode.HALF_UP);
                summaries.add(summary);
            }
        }
        return summaries;
    }

    public byte[] exportWorkbook(List<LossLedgerEntry> entries) throws IOException {
        List<LossSummary> summaries = summarize(entries);
        try (XSSFWorkbook workbook = new XSSFWorkbook();
             ByteArrayOutputStream output = new ByteArrayOutputStream()) {
            Sheet sheet = workbook.createSheet("Loss ratios");
            Row header = sheet.createRow(0);
            String[] columns = {"Product", "Period", "Paid", "Reserve", "Earned premium", "Loss ratio"};
            for (int i = 0; i < columns.length; i++) {
                header.createCell(i).setCellValue(columns[i]);
            }
            int rowIndex = 1;
            for (LossSummary summary : summaries) {
                Row row = sheet.createRow(rowIndex++);
                row.createCell(0).setCellValue(summary.product);
                row.createCell(1).setCellValue(summary.period.toString());
                row.createCell(2).setCellValue(summary.paid.doubleValue());
                row.createCell(3).setCellValue(summary.reserve.doubleValue());
                row.createCell(4).setCellValue(summary.earnedPremium.doubleValue());
                row.createCell(5).setCellValue(summary.lossRatio.doubleValue());
            }
            workbook.write(output);
            return output.toByteArray();
        }
    }

    public Path publishLocalReport(List<LossLedgerEntry> entries) throws IOException {
        byte[] workbook = exportWorkbook(entries);
        Files.createDirectories(reportDirectory);
        // Legacy fixed-name export overwrites the previous report; no object storage or versioning.
        Path report = reportDirectory.resolve("monthly-loss-ratios.xlsx");
        Files.write(report, workbook);
        return report;
    }

    public static class LossSummary {
        public final String product;
        public final YearMonth period;
        public BigDecimal paid = BigDecimal.ZERO;
        public BigDecimal reserve = BigDecimal.ZERO;
        public BigDecimal earnedPremium = BigDecimal.ZERO;
        public BigDecimal incurredLoss;
        public BigDecimal lossRatio;

        public LossSummary(String product, YearMonth period) {
            this.product = product;
            this.period = period;
        }
    }
}
