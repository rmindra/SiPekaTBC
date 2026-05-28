import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { GoogleGenerativeAI } from "https://esm.sh/@google/generative-ai"

// CORS headers sangat penting agar aplikasi Flutter bisa memanggil fungsi ini tanpa diblokir browser/sistem
const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
}

serve(async (req) => {
  // Handle preflight request (CORS) dari Flutter
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    // Menangkap pesan teks yang dikirim dari frontend Flutter
    const { message } = await req.json()
    
    // Mengambil API Key dari Supabase Secrets yang sudah kamu setup sebelumnya
    const apiKey = Deno.env.get('GEMINI_API_KEY')
    if (!apiKey) throw new Error("Gemini API Key tidak ditemukan di Supabase Secrets!")

    // Inisialisasi Gemini dengan model gemini-1.5-flash (cepat dan efisien untuk chat)
    const genAI = new GoogleGenerativeAI(apiKey)
    const model = genAI.getGenerativeModel({ model: "gemini-1.5-flash" })

    // Prompt Engineering: Membentuk karakter AI menjadi Dr. Peka
    const prompt = `Kamu adalah Dr. Peka, asisten virtual di aplikasi SiPekaTBC.
    Tugasmu menjawab pertanyaan pengguna seputar penyakit Tuberkulosis (TBC).
    Jawablah dengan bahasa Indonesia yang empatik, mudah dipahami, bersahabat, dan ringkas (maksimal 2 paragraf).
    Peringatan: Selalu ingatkan secara halus bahwa kamu bukan dokter asli dan sarankan periksa ke Faskes jika gejala berat.
    Pertanyaan pengguna: ${message}`

    const result = await model.generateContent(prompt)
    const response = await result.response
    const text = response.text()

    // Mengembalikan jawaban text kembali ke Flutter
    return new Response(
      JSON.stringify({ reply: text }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    )
  } catch (error) {
    return new Response(
      JSON.stringify({ error: error.message }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' }, status: 400 },
    )
  }
})