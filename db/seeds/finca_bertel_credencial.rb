# bin/rails runner 'load Rails.root.join("db/seeds/finca_bertel_credencial.rb")'
#
# Credencial IoT de la Finca bertel.
# - Si la finca ya tiene credencial, no la regenera (regenerar invalidaría la actual).
# - El secret_id solo existe en claro en el momento de crearlo: se escribe en un
#   archivo local con permisos 600 fuera del repositorio y NO se imprime en consola
#   ni se guarda en la base (solo queda su digest).

require "fileutils"

puts "🔑 Credencial IoT de Finca bertel..."

user  = User.find_by!(email: "andres.torres@yuca.com")
finca = Finca.find_by!(user: user, nombre: "Finca bertel")

credencial = finca.iot_credential

if credencial
  puts "   ✓ La finca ya tiene credencial. No se regenera."
else
  credencial = finca.build_iot_credential(active: true)
  raw_secret = "sec_#{SecureRandom.hex(24)}"
  credencial.secret_id = raw_secret
  credencial.save!

  ruta = File.expand_path("~/.yuca/finca_bertel_credencial.txt")
  FileUtils.mkdir_p(File.dirname(ruta))
  File.write(ruta, <<~TXT)
    Finca bertel (id #{finca.id})
    client_id: #{credencial.client_id}
    secret_id: #{raw_secret}

    Entregar por canal seguro. No compartir por chat ni por correo abierto.
  TXT
  File.chmod(0o600, ruta)

  puts "   ✓ Credencial creada para finca #{finca.id}"
  puts "   Credenciales guardadas en #{ruta} (permisos 600)"
end
puts ""
