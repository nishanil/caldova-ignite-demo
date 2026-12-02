package com.caldova.repair;

import java.io.File;
import java.io.IOException;
import java.io.Reader;
import java.io.StringReader;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Locale;
import java.util.stream.Collectors;
import org.apache.commons.csv.CSVFormat;
import org.apache.commons.csv.CSVParser;
import org.apache.commons.csv.CSVRecord;
import org.apache.commons.io.FileUtils;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

@Service
public class RepairNetworkService {
    private final List<RepairVendor> vendors = new ArrayList<>();
    private final String importPath;

    public RepairNetworkService(@Value("${caldova.vendor-import-path}") String importPath) {
        this.importPath = importPath;
    }

    public int importLocalDrop() throws IOException {
        return importVendors(new StringReader(
                FileUtils.readFileToString(new File(importPath), StandardCharsets.UTF_8)));
    }

    public synchronized int importVendors(Reader input) throws IOException {
        List<RepairVendor> imported = new ArrayList<>();
        try (CSVParser csv = CSVFormat.DEFAULT.withFirstRecordAsHeader().parse(input)) {
            for (String required : new String[]{"reference", "locality", "trade", "hourlyRate", "approved"}) {
                if (!csv.getHeaderMap().containsKey(required)) {
                    throw new IllegalArgumentException("Missing vendor column " + required);
                }
            }
            for (CSVRecord row : csv) {
                BigDecimal rate = new BigDecimal(row.get("hourlyRate"));
                String approval = row.get("approved");
                if (row.get("reference").isBlank() || row.get("locality").isBlank()
                        || row.get("trade").isBlank() || rate.signum() <= 0
                        || !(approval.equalsIgnoreCase("true") || approval.equalsIgnoreCase("false"))) {
                    throw new IllegalArgumentException("Invalid synthetic vendor row " + row.getRecordNumber());
                }
                imported.add(new RepairVendor(row.get("reference"), row.get("locality"),
                        row.get("trade"), rate, Boolean.parseBoolean(approval)));
            }
        }
        long uniqueReferences = imported.stream().map(v -> v.vendorReference).distinct().count();
        if (uniqueReferences != imported.size()) {
            throw new IllegalArgumentException("Duplicate vendor reference in import");
        }
        vendors.clear();
        vendors.addAll(imported);
        return imported.size();
    }

    public synchronized List<RepairVendor> match(String locality, String trade) {
        if (locality == null || locality.isBlank() || trade == null || trade.isBlank()) {
            throw new IllegalArgumentException("Locality and trade are required");
        }
        String area = locality.trim().toUpperCase(Locale.ROOT);
        return vendors.stream().filter(v -> v.approved && v.trade.equalsIgnoreCase(trade))
                .filter(v -> v.locality.toUpperCase(Locale.ROOT).startsWith(area))
                .sorted(Comparator.comparing(v -> v.hourlyRate))
                .collect(Collectors.toList());
    }

    public synchronized BigDecimal estimate(String vendorReference, BigDecimal laborHours,
                                            BigDecimal materials, BigDecimal taxRate) {
        if (laborHours == null || materials == null || taxRate == null
                || laborHours.signum() < 0 || materials.signum() < 0
                || taxRate.signum() < 0 || taxRate.compareTo(BigDecimal.ONE) > 0) {
            throw new IllegalArgumentException("Invalid estimate quantities");
        }
        RepairVendor vendor = vendors.stream()
                .filter(v -> v.vendorReference.equals(vendorReference) && v.approved).findFirst()
                .orElseThrow(() -> new IllegalArgumentException("No approved vendor " + vendorReference));
        return vendor.hourlyRate.multiply(laborHours).add(materials)
                .multiply(BigDecimal.ONE.add(taxRate)).setScale(2, RoundingMode.HALF_UP);
    }
}
