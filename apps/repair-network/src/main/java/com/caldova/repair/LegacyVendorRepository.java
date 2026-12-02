package com.caldova.repair;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Repository;

@Repository
public class LegacyVendorRepository {
    private final String jdbcUrl;
    private final String username;
    private final String password;

    public LegacyVendorRepository(@Value("${caldova.vendor-jdbc-url}") String jdbcUrl,
                                 @Value("${caldova.vendor-db-user}") String username,
                                 @Value("${caldova.vendor-db-password}") String password) {
        this.jdbcUrl = jdbcUrl;
        this.username = username;
        this.password = password;
    }

    public boolean isContractCurrent(String vendorReference) throws SQLException {
        try (Connection connection = DriverManager.getConnection(jdbcUrl, username, password);
             PreparedStatement query = connection.prepareStatement(
                     "SELECT COUNT(*) FROM dbo.VendorContract WHERE VendorReference = ? "
                             + "AND ExpiryDate >= GETDATE()")) {
            query.setString(1, vendorReference);
            try (ResultSet result = query.executeQuery()) {
                return result.next() && result.getInt(1) > 0;
            }
        }
    }
}
