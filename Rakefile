# frozen_string_literal: true

require 'rake'

SRC_DIR  = File.expand_path('src', __dir__)
DIST_DIR = File.expand_path('dist', __dir__)

def extension_version
  File.read(File.join(SRC_DIR, 'vicuna.rb'))[/VERSION\s*=\s*'([^']+)'/, 1]
end

desc 'Build dist/vicuna-<version>.rbz (install via Extension Manager > Install Extension)'
task :package do
  require 'zip'

  FileUtils.mkdir_p(DIST_DIR)
  rbz = File.join(DIST_DIR, "vicuna-#{extension_version}.rbz")
  FileUtils.rm_f(rbz)

  Zip::File.open(rbz, create: true) do |zip|
    Dir.glob('**/*', base: SRC_DIR).sort.each do |path|
      full = File.join(SRC_DIR, path)
      File.directory?(full) ? zip.mkdir(path) : zip.add(path, full)
    end
  end
  puts "Built #{rbz}"
end

desc 'Check Ruby syntax of every source file'
task :syntax do
  failed = Dir.glob(File.join(SRC_DIR, '**', '*.rb')).reject do |file|
    system('ruby', '-c', file, out: File::NULL)
  end
  abort "Syntax errors in:\n#{failed.join("\n")}" unless failed.empty?
  puts 'Syntax OK'
end

task default: :syntax
