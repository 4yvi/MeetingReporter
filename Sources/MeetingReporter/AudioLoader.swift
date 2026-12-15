import AVFoundation

/// Decodes an audio file into 16 kHz mono Float32 samples, the input format of Whisper.
enum AudioLoader {
    enum LoadError: Error { case unsupported, convertFailed }

    static func load16kMono(url: URL) throws -> [Float] {
        let file = try AVAudioFile(forReading: url)
        let inFormat = file.processingFormat
        guard let outFormat = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16_000,
                                            channels: 1, interleaved: false),
              let converter = AVAudioConverter(from: inFormat, to: outFormat),
              let outBuffer = AVAudioPCMBuffer(pcmFormat: outFormat, frameCapacity: 16_384) else {
            throw LoadError.unsupported
        }
        var samples: [Float] = []
        samples.reserveCapacity(Int(Double(file.length) / inFormat.sampleRate * 16_000))
        var finished = false
        while !finished {
            var convertError: NSError?
            let status = converter.convert(to: outBuffer, error: &convertError) { _, outStatus in
                guard let input = AVAudioPCMBuffer(pcmFormat: inFormat, frameCapacity: 32_768) else {
                    outStatus.pointee = .endOfStream
                    return nil
                }
                do { try file.read(into: input, frameCount: 32_768) } catch {
                    outStatus.pointee = .endOfStream
                    return nil
                }
                if input.frameLength == 0 {
                    outStatus.pointee = .endOfStream
                    return nil
                }
                outStatus.pointee = .haveData
                return input
            }
            if status == .error { throw convertError ?? LoadError.convertFailed }
            if let channel = outBuffer.floatChannelData?[0], outBuffer.frameLength > 0 {
                samples.append(contentsOf: UnsafeBufferPointer(start: channel, count: Int(outBuffer.frameLength)))
            }
            if status == .endOfStream { finished = true }
        }
        return samples
    }
}
