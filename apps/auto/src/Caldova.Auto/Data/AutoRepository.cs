using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using Newtonsoft.Json;
using Caldova.Auto.Infrastructure;
using Caldova.Auto.Models;

namespace Caldova.Auto.Data
{
    public class AutoRepository
    {
        private readonly string _connectionString;

        public AutoRepository()
            : this(AppConfiguration.AutoDbConnectionString)
        {
        }

        internal AutoRepository(string connectionString)
        {
            _connectionString = connectionString;
        }

        public AutoPolicy FindPolicy(string customerId, string policyNumber)
        {
            const string sql = @"
SELECT p.PolicyNumber,
       p.CustomerId,
       c.FullName,
       p.PolicyStatus,
       p.CoverageStartDate,
       p.CoverageEndDate,
       v.VehicleYear,
       v.Make,
       v.Model,
       v.Vin
FROM dbo.AutoPolicies p
JOIN dbo.Customers c ON c.CustomerId = p.CustomerId
JOIN dbo.Vehicles v ON v.PolicyNumber = p.PolicyNumber
WHERE p.CustomerId = @CustomerId
  AND p.PolicyNumber = @PolicyNumber;";

            using (var connection = OpenConnection())
            using (var command = new SqlCommand(sql, connection))
            {
                command.Parameters.Add("@CustomerId", SqlDbType.VarChar, 32).Value = customerId;
                command.Parameters.Add("@PolicyNumber", SqlDbType.VarChar, 32).Value = policyNumber;
                using (SqlDataReader reader = command.ExecuteReader())
                {
                    if (!reader.Read())
                    {
                        return null;
                    }
                    return new AutoPolicy
                    {
                        PolicyNumber = reader.GetString(0),
                        CustomerId = reader.GetString(1),
                        CustomerName = reader.GetString(2),
                        PolicyStatus = reader.GetString(3),
                        CoverageStartDate = reader.GetDateTime(4),
                        CoverageEndDate = reader.GetDateTime(5),
                        VehicleYear = reader.GetInt16(6),
                        Make = reader.GetString(7),
                        Model = reader.GetString(8),
                        Vin = reader.GetString(9)
                    };
                }
            }
        }

        public ClaimSubmissionResult SubmitClaim(AutoClaimDraft draft, string customerId)
        {
            string photosJson = JsonConvert.SerializeObject(
                draft.Photos.ConvertAll(
                    photo => new
                    {
                        fileName = photo.FileName,
                        storagePath = photo.StoragePath,
                        contentType = photo.ContentType,
                        sizeBytes = photo.SizeBytes
                    }
                )
            );

            try
            {
                using (var connection = OpenConnection())
                using (var command = new SqlCommand("dbo.SubmitAutoClaim", connection))
                {
                    command.CommandType = CommandType.StoredProcedure;
                    command.Parameters.Add("@SubmissionId", SqlDbType.VarChar, 64).Value = draft.SubmissionId;
                    command.Parameters.Add("@CustomerId", SqlDbType.VarChar, 32).Value = customerId;
                    command.Parameters.Add("@PolicyNumber", SqlDbType.VarChar, 32).Value = draft.PolicyNumber;
                    command.Parameters.Add("@IncidentDate", SqlDbType.Date).Value = draft.IncidentDate.Date;
                    command.Parameters.Add("@IncidentLocation", SqlDbType.NVarChar, 300).Value = draft.IncidentLocation;
                    command.Parameters.Add("@IncidentDescription", SqlDbType.NVarChar, 2000).Value = draft.IncidentDescription;
                    command.Parameters.Add("@DamageDescription", SqlDbType.NVarChar, 2000).Value = draft.DamageDescription;
                    command.Parameters.Add("@PhotosJson", SqlDbType.NVarChar, -1).Value = photosJson;

                    using (SqlDataReader reader = command.ExecuteReader())
                    {
                        if (!reader.Read())
                        {
                            throw new InvalidOperationException("The claim procedure returned no result.");
                        }
                        return new ClaimSubmissionResult
                        {
                            ClaimNumber = reader.GetString(0),
                            ClaimStatus = reader.GetString(1)
                        };
                    }
                }
            }
            catch (SqlException exception)
            {
                bool businessRejection = exception.Number >= 50001 && exception.Number <= 50099;
                throw new ClaimSubmissionException(
                    businessRejection ? exception.Message : "Claim submission failed.",
                    businessRejection,
                    exception
                );
            }
        }

        public ClaimSubmissionResult FindBySubmissionId(string submissionId)
        {
            const string sql = @"
SELECT ClaimNumber, ClaimStatus
FROM dbo.AutoClaims
WHERE SubmissionId = @SubmissionId;";

            using (var connection = OpenConnection())
            using (var command = new SqlCommand(sql, connection))
            {
                command.Parameters.Add("@SubmissionId", SqlDbType.VarChar, 64).Value = submissionId;
                using (SqlDataReader reader = command.ExecuteReader())
                {
                    return reader.Read()
                        ? new ClaimSubmissionResult
                        {
                            ClaimNumber = reader.GetString(0),
                            ClaimStatus = reader.GetString(1)
                        }
                        : null;
                }
            }
        }

        public IList<AutoClaimSummary> ListClaims()
        {
            const string sql = @"
SELECT ClaimNumber,
       PolicyNumber,
       ClaimStatus,
       IncidentDate,
       DamageDescription,
       SubmittedAtUtc
FROM dbo.AutoClaims
ORDER BY SubmittedAtUtc DESC;";

            var claims = new List<AutoClaimSummary>();
            using (var connection = OpenConnection())
            using (var command = new SqlCommand(sql, connection))
            using (SqlDataReader reader = command.ExecuteReader())
            {
                while (reader.Read())
                {
                    claims.Add(new AutoClaimSummary
                    {
                        ClaimNumber = reader.GetString(0),
                        PolicyNumber = reader.GetString(1),
                        ClaimStatus = reader.GetString(2),
                        IncidentDate = reader.GetDateTime(3),
                        DamageDescription = reader.GetString(4),
                        SubmittedAtUtc = reader.GetDateTime(5)
                    });
                }
            }
            return claims;
        }

        public IList<AutoClaimSummary> ListClaimsForCustomer(string customerId)
        {
            const string sql = @"
SELECT ClaimNumber,
       PolicyNumber,
       ClaimStatus,
       IncidentDate,
       DamageDescription,
       SubmittedAtUtc
FROM dbo.AutoClaims
WHERE CustomerId = @CustomerId
ORDER BY SubmittedAtUtc DESC;";

            var claims = new List<AutoClaimSummary>();
            using (var connection = OpenConnection())
            using (var command = new SqlCommand(sql, connection))
            {
                command.Parameters.Add("@CustomerId", SqlDbType.VarChar, 32).Value = customerId;
                using (SqlDataReader reader = command.ExecuteReader())
                {
                    while (reader.Read())
                    {
                        claims.Add(new AutoClaimSummary
                        {
                            ClaimNumber = reader.GetString(0),
                            PolicyNumber = reader.GetString(1),
                            ClaimStatus = reader.GetString(2),
                            IncidentDate = reader.GetDateTime(3),
                            DamageDescription = reader.GetString(4),
                            SubmittedAtUtc = reader.GetDateTime(5)
                        });
                    }
                }
            }
            return claims;
        }

        public AutoClaimDetails FindClaim(string claimNumber)
        {
            const string sql = @"
SELECT cl.ClaimNumber,
       cl.PolicyNumber,
       cl.ClaimStatus,
       cl.IncidentDate,
       cl.DamageDescription,
       cl.SubmittedAtUtc,
       c.FullName,
       CONCAT(v.VehicleYear, ' ', v.Make, ' ', v.Model),
       v.Vin,
       cl.IncidentLocation,
       cl.IncidentDescription
FROM dbo.AutoClaims cl
JOIN dbo.Customers c ON c.CustomerId = cl.CustomerId
JOIN dbo.Vehicles v ON v.PolicyNumber = cl.PolicyNumber
WHERE cl.ClaimNumber = @ClaimNumber;";

            using (var connection = OpenConnection())
            using (var command = new SqlCommand(sql, connection))
            {
                command.Parameters.Add("@ClaimNumber", SqlDbType.VarChar, 32).Value = claimNumber;
                using (SqlDataReader reader = command.ExecuteReader())
                {
                    if (!reader.Read())
                    {
                        return null;
                    }
                    return new AutoClaimDetails
                    {
                        ClaimNumber = reader.GetString(0),
                        PolicyNumber = reader.GetString(1),
                        ClaimStatus = reader.GetString(2),
                        IncidentDate = reader.GetDateTime(3),
                        DamageDescription = reader.GetString(4),
                        SubmittedAtUtc = reader.GetDateTime(5),
                        CustomerName = reader.GetString(6),
                        VehicleDescription = reader.GetString(7),
                        Vin = reader.GetString(8),
                        IncidentLocation = reader.GetString(9),
                        IncidentDescription = reader.GetString(10),
                        Photos = FindPhotos(claimNumber),
                        History = FindHistory(claimNumber)
                    };
                }
            }
        }

        public StoredPhoto FindPhoto(string claimNumber, long photoId)
        {
            const string sql = @"
SELECT p.PhotoId, p.FileName, p.StoragePath, p.ContentType, p.SizeBytes
FROM dbo.AutoClaimPhotos p
JOIN dbo.AutoClaims c ON c.ClaimId = p.ClaimId
WHERE c.ClaimNumber = @ClaimNumber
  AND p.PhotoId = @PhotoId;";

            using (var connection = OpenConnection())
            using (var command = new SqlCommand(sql, connection))
            {
                command.Parameters.Add("@ClaimNumber", SqlDbType.VarChar, 32).Value = claimNumber;
                command.Parameters.Add("@PhotoId", SqlDbType.BigInt).Value = photoId;
                using (SqlDataReader reader = command.ExecuteReader())
                {
                    return reader.Read() ? MapPhoto(reader) : null;
                }
            }
        }

        public void RecordClaimViewed(string claimNumber)
        {
            using (var connection = OpenConnection())
            using (var command = new SqlCommand("dbo.RecordAutoClaimViewed", connection))
            {
                command.CommandType = CommandType.StoredProcedure;
                command.Parameters.Add("@ClaimNumber", SqlDbType.VarChar, 32).Value = claimNumber;
                command.ExecuteNonQuery();
            }
        }

        public void TransitionClaim(string claimNumber, string targetStatus, string note)
        {
            try
            {
                using (var connection = OpenConnection())
                using (var command = new SqlCommand("dbo.TransitionAutoClaim", connection))
                {
                    command.CommandType = CommandType.StoredProcedure;
                    command.Parameters.Add("@ClaimNumber", SqlDbType.VarChar, 32).Value = claimNumber;
                    command.Parameters.Add("@TargetStatus", SqlDbType.VarChar, 20).Value = targetStatus;
                    command.Parameters.Add("@Note", SqlDbType.NVarChar, 1000).Value = note;
                    command.ExecuteNonQuery();
                }
            }
            catch (SqlException exception)
            {
                string message = exception.Number >= 50020 && exception.Number <= 50029
                    ? exception.Message
                    : "The claim status could not be updated.";
                throw new ClaimWorkflowException(message, exception);
            }
        }

        private IList<StoredPhoto> FindPhotos(string claimNumber)
        {
            const string sql = @"
SELECT p.PhotoId, p.FileName, p.StoragePath, p.ContentType, p.SizeBytes
FROM dbo.AutoClaimPhotos p
JOIN dbo.AutoClaims c ON c.ClaimId = p.ClaimId
WHERE c.ClaimNumber = @ClaimNumber
ORDER BY p.PhotoId;";

            var photos = new List<StoredPhoto>();
            using (var connection = OpenConnection())
            using (var command = new SqlCommand(sql, connection))
            {
                command.Parameters.Add("@ClaimNumber", SqlDbType.VarChar, 32).Value = claimNumber;
                using (SqlDataReader reader = command.ExecuteReader())
                {
                    while (reader.Read())
                    {
                        photos.Add(MapPhoto(reader));
                    }
                }
            }
            return photos;
        }

        private IList<ClaimHistoryEntry> FindHistory(string claimNumber)
        {
            const string sql = @"
SELECT a.EventType, a.Persona, a.Note, a.OccurredAtUtc
FROM dbo.ClaimAudit a
JOIN dbo.AutoClaims c ON c.ClaimId = a.ClaimId
WHERE c.ClaimNumber = @ClaimNumber
ORDER BY a.OccurredAtUtc, a.AuditId;";

            var history = new List<ClaimHistoryEntry>();
            using (var connection = OpenConnection())
            using (var command = new SqlCommand(sql, connection))
            {
                command.Parameters.Add("@ClaimNumber", SqlDbType.VarChar, 32).Value = claimNumber;
                using (SqlDataReader reader = command.ExecuteReader())
                {
                    while (reader.Read())
                    {
                        history.Add(new ClaimHistoryEntry
                        {
                            EventType = reader.GetString(0),
                            Persona = reader.GetString(1),
                            Note = reader.IsDBNull(2) ? null : reader.GetString(2),
                            OccurredAtUtc = reader.GetDateTime(3)
                        });
                    }
                }
            }
            return history;
        }

        private static StoredPhoto MapPhoto(SqlDataReader reader)
        {
            return new StoredPhoto
            {
                PhotoId = reader.GetInt64(0),
                FileName = reader.GetString(1),
                StoragePath = reader.GetString(2),
                ContentType = reader.GetString(3),
                SizeBytes = reader.GetInt64(4)
            };
        }

        private SqlConnection OpenConnection()
        {
            var connection = new SqlConnection(_connectionString);
            connection.Open();
            return connection;
        }
    }
}
