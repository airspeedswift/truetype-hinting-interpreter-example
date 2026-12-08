/// Wrapper around a `preserveNone` thin opcode handler so `Span<OpcodeHandler>`
/// can be threaded in registers across `become` tail calls without a recursive typealias.
struct OpcodeHandler: Sendable {
  typealias Fn =
    @Sendable @callingConvention(preserveNone) @convention(thin) (
      inout SwiftTrueTypeInterpreter.State,
      Span<OpcodeHandler>,
      UInt8
    ) -> SwiftTrueTypeInterpreter.InterpreterError?

  let invoke: Fn

  init(_ invoke: Fn) {
    self.invoke = invoke
  }
}

extension SwiftTrueTypeInterpreter {
  /// TrueType hinting program opcodes and their implementations.
  enum Opcode: UInt8, CaseIterable {
    case SVTCA_Y = 0x00
    case SVTCA_X = 0x01
    case SPVTCA_Y = 0x02
    case SPVTCA_X = 0x03
    case SFVTCA_Y = 0x04
    case SFVTCA_X = 0x05
    case SPVTL = 0x06
    case SFVTL = 0x08
    case SPVFS = 0x0A
    case SFVFS = 0x0B
    case GPV = 0x0C
    case GFV = 0x0D
    case SFVTPV = 0x0E
    case ISECT = 0x0F
    case SRP0 = 0x10
    case SRP1 = 0x11
    case SRP2 = 0x12
    case SZP0 = 0x13
    case SZP1 = 0x14
    case SZP2 = 0x15
    case SZPS = 0x16
    case SLOOP = 0x17
    case RTG = 0x18
    case RTHG = 0x19
    case SMD = 0x1A
    case ELSE = 0x1B
    case JMPR = 0x1C
    case SCVTCI = 0x1D
    case SSWCI = 0x1E
    case SSW = 0x1F
    case DUP = 0x20
    case POP = 0x21
    case CLEAR = 0x22
    case SWAP = 0x23
    case DEPTH = 0x24
    case CINDEX = 0x25
    case MINDEX = 0x26
    case ALIGNPTS = 0x27
    case UTP = 0x29
    case LOOPCALL = 0x2A
    case CALL = 0x2B
    case FDEF = 0x2C
    case ENDF = 0x2D
    case MDAP = 0x2E
    case IUP_Y = 0x30
    case IUP_X = 0x31
    case SHP = 0x32
    case SHC = 0x34
    case SHZ = 0x36
    case SHPIX = 0x38
    case IP = 0x39
    case MSIRP = 0x3A
    case ALIGNRP = 0x3C
    case RTDG = 0x3D
    case MIAP = 0x3E
    case NPUSHB = 0x40
    case NPUSHW = 0x41
    case WS = 0x42
    case RS = 0x43
    case WCVTP = 0x44
    case RCVT = 0x45
    case GC = 0x46
    case SCFS = 0x48
    case MD = 0x49
    case MPPEM = 0x4B
    case MPS = 0x4C
    case FLIPON = 0x4D
    case FLIPOFF = 0x4E
    case DEBUG = 0x4F
    case LT = 0x50
    case LTEQ = 0x51
    case GT = 0x52
    case GTEQ = 0x53
    case EQ = 0x54
    case NEQ = 0x55
    case ODD = 0x56
    case EVEN = 0x57
    case IF = 0x58
    case EIF = 0x59
    case AND = 0x5A
    case OR = 0x5B
    case NOT = 0x5C
    case DELTAP1 = 0x5D
    case SDB = 0x5E
    case SDS = 0x5F
    case ADD = 0x60
    case SUB = 0x61
    case DIV = 0x62
    case MUL = 0x63
    case ABS = 0x64
    case NEG = 0x65
    case FLOOR = 0x66
    case CEILING = 0x67
    case ROUND = 0x68
    case NROUND = 0x6C
    case WCVTF = 0x70
    case DELTAP2 = 0x71
    case DELTAP3 = 0x72
    case DELTAC1 = 0x73
    case DELTAC2 = 0x74
    case DELTAC3 = 0x75
    case SROUND = 0x76
    case S45ROUND = 0x77
    case JROT = 0x78
    case JROF = 0x79
    case ROFF = 0x7A
    case Reserved = 0x7B
    case RUTG = 0x7C
    case RDTG = 0x7D
    case SANGW = 0x7E
    case AA = 0x7F
    case FLIPPT = 0x80
    case FLIPRGON = 0x81
    case FLIPRGOFF = 0x82
    case SCANCTRL = 0x85
    case SDPVTL = 0x86
    case GETINFO = 0x88
    case IDEF = 0x89
    case ROLL = 0x8A
    case MAX = 0x8B
    case MIN = 0x8C
    case SCANTYPE = 0x8D
    case INSTCTRL = 0x8E
    case GETVARIATION = 0x91
    case GETDATA = 0x92
    case PUSHB = 0xB0
    case PUSHW = 0xB8
    case MDRP = 0xC0
    case MIRP = 0xE0

    /// Returns the range of instructions covered by this opcode.
    ///
    /// - Returns: Closed range of instruction values
    var range: ClosedRange<RawValue> {
      switch self {
      case .SPVTL: 0x06...0x07
      case .SFVTL: 0x08...0x09
      case .MDAP: 0x2E...0x2F
      case .SHP: 0x32...0x33
      case .SHC: 0x34...0x35
      case .SHZ: 0x36...0x37
      case .MSIRP: 0x3A...0x3B
      case .MIAP: 0x3E...0x3F
      case .GC: 0x46...0x47
      case .MD: 0x49...0x4A
      case .ROUND: 0x68...0x6B
      case .NROUND: 0x6C...0x6F
      case .SDPVTL: 0x86...0x87
      case .PUSHB: 0xB0...0xB7
      case .PUSHW: 0xB8...0xBF
      case .MDRP: 0xC0...0xDF
      case .MIRP: 0xE0...0xFF
      default: rawValue...rawValue
      }
    }

    /// Returns the range of instructions covered by this opcode as integers.
    ///
    /// - Returns: Closed range of instruction values as Int
    var intRange: ClosedRange<Int> {
      let raw = range
      return Int(raw.lowerBound)...Int(raw.upperBound)
    }

    /// Returns the number of instructions covered by this opcode.
    ///
    /// - Returns: Count of instructions in the opcode's range
    var count: Int { range.count }

    /// Returns the implementation function for this opcode.
    fileprivate var handler: OpcodeHandler {
      switch self {
      case .AA: OpcodeHandler(step_AA)
      case .ABS: OpcodeHandler(step_ABS)
      case .ADD: OpcodeHandler(step_ADD)
      case .ALIGNPTS: OpcodeHandler(step_ALIGNPTS)
      case .ALIGNRP: OpcodeHandler(step_ALIGNRP)
      case .AND: OpcodeHandler(step_AND)
      case .CALL: OpcodeHandler(step_CALL)
      case .CEILING: OpcodeHandler(step_CEILING)
      case .CINDEX: OpcodeHandler(step_CINDEX)
      case .CLEAR: OpcodeHandler(step_CLEAR)
      case .DEBUG: OpcodeHandler(step_DEBUG)
      case .DELTAC1: OpcodeHandler(step_DELTAC1)
      case .DELTAC2: OpcodeHandler(step_DELTAC2)
      case .DELTAC3: OpcodeHandler(step_DELTAC3)
      case .DELTAP1: OpcodeHandler(step_DELTAP1)
      case .DELTAP2: OpcodeHandler(step_DELTAP2)
      case .DELTAP3: OpcodeHandler(step_DELTAP3)
      case .DEPTH: OpcodeHandler(step_DEPTH)
      case .DIV: OpcodeHandler(step_DIV)
      case .DUP: OpcodeHandler(step_DUP)
      case .EIF: OpcodeHandler(step_EIF)
      case .ELSE: OpcodeHandler(step_ELSE)
      case .ENDF: OpcodeHandler(step_ENDF)
      case .EQ: OpcodeHandler(step_EQ)
      case .EVEN: OpcodeHandler(step_EVEN)
      case .FDEF: OpcodeHandler(step_FDEF)
      case .FLIPOFF: OpcodeHandler(step_FLIPOFF)
      case .FLIPON: OpcodeHandler(step_FLIPON)
      case .FLIPPT: OpcodeHandler(step_FLIPPT)
      case .FLIPRGOFF: OpcodeHandler(step_FLIPRGOFF)
      case .FLIPRGON: OpcodeHandler(step_FLIPRGON)
      case .FLOOR: OpcodeHandler(step_FLOOR)
      case .GC: OpcodeHandler(step_GC)
      case .GETDATA: OpcodeHandler(step_GETDATA)
      case .GETINFO: OpcodeHandler(step_GETINFO)
      case .GETVARIATION: OpcodeHandler(step_GETVARIATION)
      case .GFV: OpcodeHandler(step_GFV)
      case .GPV: OpcodeHandler(step_GPV)
      case .GT: OpcodeHandler(step_GT)
      case .GTEQ: OpcodeHandler(step_GTEQ)
      case .IDEF: OpcodeHandler(step_IDEF)
      case .IF: OpcodeHandler(step_IF)
      case .INSTCTRL: OpcodeHandler(step_INSTCTRL)
      case .IP: OpcodeHandler(step_IP)
      case .ISECT: OpcodeHandler(step_ISECT)
      case .IUP_X: OpcodeHandler(step_IUPX)
      case .IUP_Y: OpcodeHandler(step_IUPY)
      case .JMPR: OpcodeHandler(step_JMPR)
      case .JROF: OpcodeHandler(step_JROF)
      case .JROT: OpcodeHandler(step_JROT)
      case .LOOPCALL: OpcodeHandler(step_LOOPCALL)
      case .LT: OpcodeHandler(step_LT)
      case .LTEQ: OpcodeHandler(step_LTEQ)
      case .MAX: OpcodeHandler(step_MAX)
      case .MD: OpcodeHandler(step_MD)
      case .MDAP: OpcodeHandler(step_MDAP)
      case .MDRP: OpcodeHandler(step_MDRP)
      case .MIAP: OpcodeHandler(step_MIAP)
      case .MIN: OpcodeHandler(step_MIN)
      case .MINDEX: OpcodeHandler(step_MINDEX)
      case .MIRP: OpcodeHandler(step_MIRP)
      case .MPPEM: OpcodeHandler(step_MPPEM)
      case .MPS: OpcodeHandler(step_MPS)
      case .MSIRP: OpcodeHandler(step_MSIRP)
      case .MUL: OpcodeHandler(step_MUL)
      case .NEG: OpcodeHandler(step_NEG)
      case .NEQ: OpcodeHandler(step_NEQ)
      case .NOT: OpcodeHandler(step_NOT)
      case .NPUSHB: OpcodeHandler(step_NPUSHB)
      case .NPUSHW: OpcodeHandler(step_NPUSHW)
      case .NROUND: OpcodeHandler(step_NROUND)
      case .ODD: OpcodeHandler(step_ODD)
      case .OR: OpcodeHandler(step_OR)
      case .POP: OpcodeHandler(step_POP)
      case .PUSHB: OpcodeHandler(step_PUSHB)
      case .PUSHW: OpcodeHandler(step_PUSHW)
      case .RCVT: OpcodeHandler(step_RCVT)
      case .RDTG: OpcodeHandler(step_RDTG)
      case .Reserved: OpcodeHandler(step_InstructionIllegal)  // reserved for data compression
      case .ROFF: OpcodeHandler(step_ROFF)
      case .ROLL: OpcodeHandler(step_ROLL)
      case .ROUND: OpcodeHandler(step_ROUND)
      case .RS: OpcodeHandler(step_RS)
      case .RTDG: OpcodeHandler(step_RTDG)
      case .RTG: OpcodeHandler(step_RTG)
      case .RTHG: OpcodeHandler(step_RTHG)
      case .RUTG: OpcodeHandler(step_RUTG)
      case .S45ROUND: OpcodeHandler(step_S45ROUND)
      case .SANGW: OpcodeHandler(step_SANGW)
      case .SCANCTRL: OpcodeHandler(step_SCANCTRL)
      case .SCANTYPE: OpcodeHandler(step_SCANTYPE)
      case .SCFS: OpcodeHandler(step_SCFS)
      case .SCVTCI: OpcodeHandler(step_SCVTCI)
      case .SDB: OpcodeHandler(step_SDB)
      case .SDPVTL: OpcodeHandler(step_SDPVTL)
      case .SDS: OpcodeHandler(step_SDS)
      case .SFVFS: OpcodeHandler(step_SFVFS)
      case .SFVTCA_X: OpcodeHandler(step_SFVTCA_X)
      case .SFVTCA_Y: OpcodeHandler(step_SFVTCA_Y)
      case .SFVTL: OpcodeHandler(step_SFVTL)
      case .SFVTPV: OpcodeHandler(step_SFVTPV)
      case .SHC: OpcodeHandler(step_SHC)
      case .SHP: OpcodeHandler(step_SHP)
      case .SHPIX: OpcodeHandler(step_SHPIX)
      case .SHZ: OpcodeHandler(step_SHZ)
      case .SLOOP: OpcodeHandler(step_SLOOP)
      case .SMD: OpcodeHandler(step_SMD)
      case .SPVFS: OpcodeHandler(step_SPVFS)
      case .SPVTCA_X: OpcodeHandler(step_SPVTCA_X)
      case .SPVTCA_Y: OpcodeHandler(step_SPVTCA_Y)
      case .SPVTL: OpcodeHandler(step_SPVTL)
      case .SROUND: OpcodeHandler(step_SROUND)
      case .SRP0: OpcodeHandler(step_SRP0)
      case .SRP1: OpcodeHandler(step_SRP1)
      case .SRP2: OpcodeHandler(step_SRP2)
      case .SSW: OpcodeHandler(step_SSW)
      case .SSWCI: OpcodeHandler(step_SSWCI)
      case .SUB: OpcodeHandler(step_SUB)
      case .SVTCA_X: OpcodeHandler(step_SVTCA_X)
      case .SVTCA_Y: OpcodeHandler(step_SVTCA_Y)
      case .SWAP: OpcodeHandler(step_SWAP)
      case .SZP0: OpcodeHandler(step_SZP0)
      case .SZP1: OpcodeHandler(step_SZP1)
      case .SZP2: OpcodeHandler(step_SZP2)
      case .SZPS: OpcodeHandler(step_SZPS)
      case .UTP: OpcodeHandler(step_UTP)
      case .WCVTF: OpcodeHandler(step_WCVTF)
      case .WCVTP: OpcodeHandler(step_WCVTP)
      case .WS: OpcodeHandler(step_WS)
      }
    }

    /// Extracts immediate value from instruction within this opcode's range.
    ///
    /// - Parameter instruction: Instruction byte to decode
    /// - Returns: Immediate value (0-based offset within range)
    @inline(always)
    func immediate(for instruction: UInt8) -> Int {
      assert(self.range.contains(instruction))
      return .init(instruction &- self.rawValue)
    }

    /// Decodes count value from instruction (1-based).
    ///
    /// - Parameter instruction: Instruction byte to decode
    /// - Returns: Count value (1-based offset within range)
    @inline(always)
    func decodeCount(from instruction: UInt8) -> Int {
      .init(instruction &- self.rawValue) &+ 1
    }
  }

  /// Dispatch table for the `become`-threaded interpreter.
  static let dispatch: [OpcodeHandler] = {
    let patch = OpcodeHandler(step_InstructionPatch)
    let pushB0 = OpcodeHandler(step_PUSHB0)
    let pushW0 = OpcodeHandler(step_PUSHW0)
    var result: [OpcodeHandler] = .init(repeating: patch, count: Int(UInt8.max) + 1)
    for op in Opcode.allCases {
      result.replaceSubrange(op.intRange, with: repeatElement(op.handler, count: op.count))
    }
    result[Int(SwiftTrueTypeInterpreter.Opcode.PUSHB.rawValue)] = pushB0
    result[Int(SwiftTrueTypeInterpreter.Opcode.PUSHW.rawValue)] = pushW0
    return result
  }()

}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_AA(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_AA(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_ABS(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_ABS(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_ADD(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_ADD(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_ALIGNPTS(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_ALIGNPTS(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_ALIGNRP(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_ALIGNRP(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_AND(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_AND(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_CALL(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_CALL(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_CEILING(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_CEILING(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_CINDEX(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_CINDEX(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_CLEAR(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_CLEAR(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_DEBUG(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_DEBUG(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_DELTAC1(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_DELTAC1(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_DELTAC2(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_DELTAC2(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_DELTAC3(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_DELTAC3(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_DELTAP1(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_DELTAP1(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_DELTAP2(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_DELTAP2(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_DELTAP3(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_DELTAP3(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_DEPTH(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_DEPTH(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_DIV(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_DIV(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_DUP(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_DUP(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_EIF(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_EIF(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_ELSE(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_ELSE(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_ENDF(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_ENDF(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_EQ(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_EQ(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_EVEN(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_EVEN(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_FDEF(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_FDEF(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_FLIPOFF(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_FLIPOFF(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_FLIPON(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_FLIPON(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_FLIPPT(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_FLIPPT(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_FLIPRGOFF(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_FLIPRGOFF(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_FLIPRGON(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_FLIPRGON(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_FLOOR(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_FLOOR(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_GC(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_GC(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_GETDATA(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_GETDATA(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_GETINFO(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_GETINFO(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_GETVARIATION(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_GETVARIATION(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_GFV(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_GFV(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_GPV(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_GPV(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_GT(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_GT(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_GTEQ(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_GTEQ(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_IDEF(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_IDEF(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_IF(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_IF(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_INSTCTRL(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_INSTCTRL(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_IP(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_IP(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_ISECT(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_ISECT(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_IUPX(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_IUPX(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_IUPY(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_IUPY(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_InstructionIllegal(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_InstructionIllegal(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_InstructionPatch(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_InstructionPatch(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_JMPR(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_JMPR(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_JROF(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_JROF(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_JROT(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_JROT(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_LOOPCALL(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_LOOPCALL(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_LT(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_LT(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_LTEQ(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_LTEQ(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_MAX(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_MAX(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_MD(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_MD(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_MDAP(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_MDAP(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_MDRP(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_MDRP(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_MIAP(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_MIAP(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_MIN(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_MIN(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_MINDEX(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_MINDEX(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_MIRP(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_MIRP(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_MPPEM(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_MPPEM(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_MPS(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_MPS(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_MSIRP(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_MSIRP(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_MUL(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_MUL(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_NEG(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_NEG(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_NEQ(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_NEQ(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_NOT(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_NOT(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_NPUSHB(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_NPUSHB(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_NPUSHW(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_NPUSHW(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_NROUND(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_NROUND(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_ODD(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_ODD(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_OR(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_OR(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_POP(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_POP(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_PUSHB(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_PUSHB(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_PUSHB0(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_PUSHB0(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_PUSHW(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_PUSHW(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_PUSHW0(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_PUSHW0(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_RCVT(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_RCVT(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_RDTG(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_RDTG(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_ROFF(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_ROFF(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_ROLL(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_ROLL(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_ROUND(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_ROUND(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_RS(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_RS(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_RTDG(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_RTDG(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_RTG(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_RTG(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_RTHG(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_RTHG(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_RUTG(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_RUTG(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_S45ROUND(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_S45ROUND(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SANGW(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SANGW(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SCANCTRL(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SCANCTRL(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SCANTYPE(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SCANTYPE(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SCFS(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SCFS(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SCVTCI(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SCVTCI(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SDB(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SDB(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SDPVTL(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SDPVTL(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SDS(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SDS(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SFVFS(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SFVFS(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SFVTCA_X(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SFVTCA_X(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SFVTCA_Y(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SFVTCA_Y(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SFVTL(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SFVTL(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SFVTPV(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SFVTPV(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SHC(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SHC(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SHP(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SHP(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SHPIX(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SHPIX(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SHZ(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SHZ(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SLOOP(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SLOOP(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SMD(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SMD(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SPVFS(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SPVFS(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SPVTCA_X(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SPVTCA_X(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SPVTCA_Y(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SPVTCA_Y(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SPVTL(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SPVTL(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SROUND(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SROUND(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SRP0(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SRP0(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SRP1(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SRP1(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SRP2(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SRP2(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SSW(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SSW(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SSWCI(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SSWCI(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SUB(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SUB(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SVTCA_X(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SVTCA_X(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SVTCA_Y(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SVTCA_Y(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SWAP(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SWAP(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SZP0(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SZP0(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SZP1(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SZP1(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SZP2(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SZP2(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_SZPS(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_SZPS(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_UTP(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_UTP(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_WCVTF(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_WCVTF(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_WCVTP(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_WCVTP(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}

@_optimize(speed) @Sendable @callingConvention(preserveNone)
private func step_WS(
  _ state: inout SwiftTrueTypeInterpreter.State,
  _ dispatch: Span<OpcodeHandler>,
  _ opcode: UInt8
) -> SwiftTrueTypeInterpreter.InterpreterError? {
  do {
    try SwiftTrueTypeInterpreter.impl_WS(&state, opcode)
  } catch {
    return error
  }
  guard let next = state.executionState.nextInstruction() else {
    return nil
  }
  become dispatch[Int(next)].invoke(&state, dispatch, next)
}
