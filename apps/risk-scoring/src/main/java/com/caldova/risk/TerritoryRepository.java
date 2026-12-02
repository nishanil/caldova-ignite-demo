package com.caldova.risk;

import java.util.List;
import java.util.Map;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

@Repository
public class TerritoryRepository {
    private final JdbcTemplate database;

    public TerritoryRepository(JdbcTemplate database) {
        this.database = database;
    }

    public List<Map<String, Object>> loadTerritoryFactors(String territoryCode) {
        // Intentional educational debt: legacy rating SQL concatenates a business input.
        return database.queryForList("SELECT territory_code, loading FROM territory_factors "
                + "WHERE territory_code = '" + territoryCode + "'");
    }
}
