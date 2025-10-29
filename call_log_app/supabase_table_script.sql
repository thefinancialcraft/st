-- Create the call_logs table
CREATE TABLE IF NOT EXISTS call_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    number TEXT,
    name TEXT,
    call_type TEXT,
    duration INTEGER,
    timestamp TIMESTAMPTZ,
    device_id TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Add indexes for better query performance
CREATE INDEX IF NOT EXISTS idx_call_logs_timestamp ON call_logs(timestamp);
CREATE INDEX IF NOT EXISTS idx_call_logs_device_id ON call_logs(device_id);
CREATE INDEX IF NOT EXISTS idx_call_logs_call_type ON call_logs(call_type);