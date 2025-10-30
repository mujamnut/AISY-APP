-- Create crop_task_templates table
-- Table untuk menyimpan template task berdasarkan jenis tanaman

CREATE TABLE IF NOT EXISTS crop_task_templates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    crop_type VARCHAR(100) NOT NULL, -- jenis tanaman (padi, jagung, sayur dll)
    task_name VARCHAR(200) NOT NULL, -- nama task
    task_description TEXT, -- deskripsi task
    sequence_order INTEGER NOT NULL DEFAULT 1, -- urutan task dalam proses
    days_after_planting INTEGER DEFAULT 0, -- hari selepas menanam task muncul
    days_before_harvest INTEGER, -- hari sebelum tuai task perlu siap
    is_required BOOLEAN DEFAULT true, -- task wajib atau optional
    estimated_duration INTEGER DEFAULT 1, -- anggaran masa dalam jam
    priority_level INTEGER DEFAULT 1, -- keutamaan task (1=highest, 5=lowest)
    season VARCHAR(50), -- musim task applicable (tengkujuh, kemarau, semua)
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id),
    is_active BOOLEAN DEFAULT true
);

-- Add indexes for performance
CREATE INDEX idx_crop_task_templates_crop_type ON crop_task_templates(crop_type);
CREATE INDEX idx_crop_task_templates_sequence ON crop_task_templates(crop_type, sequence_order);
CREATE INDEX idx_crop_task_templates_active ON crop_task_templates(is_active);

-- Insert default templates for padi (rice)
INSERT INTO crop_task_templates (crop_type, task_name, task_description, sequence_order, days_after_planting, is_required, estimated_duration, priority_level) VALUES
('padi', 'Penyediaan Tanah', 'Membersihkan kawasan, bajak, dan ratakan tanah', 1, 0, true, 8, 1),
('padi', 'Pembuatan Batas', 'Membuat batas penanaman dan saluran air', 2, 1, true, 4, 1),
('padi', 'Penanaman Benih', 'Menanam benih padi yang telah disemai', 3, 2, true, 6, 1),
('padi', 'Pembajaan Pertama', 'Memberi baja urea 25kg/ha', 4, 15, true, 2, 2),
('padi', 'Penyiraman Pertama', 'Mengairi sawah dengan tinggi air 5-10cm', 5, 20, true, 3, 2),
('padi', 'Kawalan Rumpai', 'Membersihkan rumpai di kawasan sawah', 6, 25, true, 6, 3),
('padi', 'Pembajaan Kedua', 'Memberi baja NPK 15:15:15', 7, 35, true, 2, 2),
('padi', 'Kawalan Serangga', 'Memantau dan kawal serangga perosak', 8, 45, true, 4, 2),
('padi', 'Penyaliran Air', 'Mengurangkan air untuk persediaan tuaian', 9, 85, true, 3, 2),
('padi', 'Tuaian', 'Menuai padi apabila masak', 10, 90, true, 12, 1),

-- Templates untuk jagung
('jagung', 'Penyediaan Tanah', 'Membersihkan kawasan, bajak, dan tambah baja organik', 1, 0, true, 6, 1),
('jagung', 'Penanaman Benih', 'Menanam benih jagung dengan jarak 75x25cm', 2, 1, true, 4, 1),
('jagung', 'Pembajaan Pertama', 'Memberi baja tumbuhan NPK 15:15:15', 3, 20, true, 2, 2),
('jagung', 'Penyiangan', 'Membersihkan rumpai di sekeliling pokok', 4, 30, true, 5, 3),
('jagung', 'Pembajaan Kedua', 'Memberi baja urea sebagai pembajaan susulan', 5, 45, true, 2, 2),
('jagung', 'Kawalan Serangga', 'Memantau perosak seperti ulat pengorek batang', 6, 60, true, 4, 2),
('jagung', 'Tuaian', 'Menuai jagung apabila masak', 7, 75, true, 8, 1),

-- Templates untuk sayur (contoh: sayur hijau)
('sayur', 'Penyediaan Tanah', 'Membuat batas penanaman dan tambah kompos', 1, 0, true, 3, 1),
('sayur', 'Penanaman Benih', 'Menanam benih sayur dalam nursery atau terus', 2, 1, true, 2, 1),
('sayur', 'Pembajaan Organik', 'Memberi baja organik atau kompos', 3, 7, true, 1, 2),
('sayur', 'Penyiraman', 'Menyiram setiap hari atau 2 hari sekali', 4, 3, true, 1, 2),
('sayur', 'Kawalan Serangga', 'Menggunakan pestisid organik jika perlu', 5, 14, true, 2, 3),
('sayur', 'Tuaian', 'Menuai sayur apabila cukup umur', 6, 30, true, 2, 1);

-- Create trigger to update updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_crop_task_templates_updated_at
    BEFORE UPDATE ON crop_task_templates
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();