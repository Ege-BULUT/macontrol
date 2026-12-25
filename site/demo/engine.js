//region block: polyfills
if (typeof Math.imul === 'undefined') {
  Math.imul = function imul(a, b) {
    return (a & 4.29490176E9) * (b & 65535) + (a & 65535) * (b | 0) | 0;
  };
}
if (typeof ArrayBuffer.isView === 'undefined') {
  ArrayBuffer.isView = function (a) {
    return a != null && a.__proto__ != null && a.__proto__.__proto__ === Int8Array.prototype.__proto__;
  };
}
if (typeof Array.prototype.fill === 'undefined') {
  // Polyfill from https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Array/fill#Polyfill
  Object.defineProperty(Array.prototype, 'fill', {value: function (value) {
    // Steps 1-2.
    if (this == null) {
      throw new TypeError('this is null or not defined');
    }
    var O = Object(this); // Steps 3-5.
    var len = O.length >>> 0; // Steps 6-7.
    var start = arguments[1];
    var relativeStart = start >> 0; // Step 8.
    var k = relativeStart < 0 ? Math.max(len + relativeStart, 0) : Math.min(relativeStart, len); // Steps 9-10.
    var end = arguments[2];
    var relativeEnd = end === undefined ? len : end >> 0; // Step 11.
    var finalValue = relativeEnd < 0 ? Math.max(len + relativeEnd, 0) : Math.min(relativeEnd, len); // Step 12.
    while (k < finalValue) {
      O[k] = value;
      k++;
    }
    ; // Step 13.
    return O;
  }});
}
[Int8Array, Int16Array, Uint16Array, Int32Array, Float32Array, Float64Array].forEach(function (TypedArray) {
  if (typeof TypedArray.prototype.fill === 'undefined') {
    Object.defineProperty(TypedArray.prototype, 'fill', {value: Array.prototype.fill});
  }
});
if (typeof Math.clz32 === 'undefined') {
  Math.clz32 = function (log, LN2) {
    return function (x) {
      var asUint = x >>> 0;
      if (asUint === 0) {
        return 32;
      }
      return 31 - (log(asUint) / LN2 | 0) | 0; // the "| 0" acts like math.floor
    };
  }(Math.log, Math.LN2);
}
if (typeof Math.hypot === 'undefined') {
  Math.hypot = function () {
    var y = 0;
    var length = arguments.length;
    for (var i = 0; i < length; i++) {
      if (arguments[i] === Infinity || arguments[i] === -Infinity) {
        return Infinity;
      }
      y += arguments[i] * arguments[i];
    }
    return Math.sqrt(y);
  };
}
//endregion
//region block: imports
var imul_0 = Math.imul;
var isView = ArrayBuffer.isView;
var clz32 = Math.clz32;
var hypot = Math.hypot;
//endregion
//region block: pre-declaration
initMetadataForInterface(CharSequence, 'CharSequence');
initMetadataForInterface(Comparable, 'Comparable');
initMetadataForClass(Number_0, 'Number');
initMetadataForClass(asIterable$$inlined$Iterable$1);
initMetadataForClass(Char, 'Char', VOID, VOID, [Comparable]);
initMetadataForInterface(Collection, 'Collection');
initMetadataForInterface(KtList, 'List', VOID, VOID, [Collection]);
initMetadataForInterface(Entry, 'Entry');
initMetadataForInterface(KtMap, 'Map');
initMetadataForInterface(KtSet, 'Set', VOID, VOID, [Collection]);
initMetadataForInterface(MutableIterable, 'MutableIterable');
initMetadataForCompanion(Companion);
initMetadataForClass(Enum, 'Enum', VOID, VOID, [Comparable]);
initMetadataForCompanion(Companion_0);
initMetadataForClass(Long, 'Long', VOID, Number_0, [Comparable]);
initMetadataForInterface(FunctionAdapter, 'FunctionAdapter');
initMetadataForInterface(Comparator, 'Comparator');
initMetadataForObject(Unit, 'Unit');
initMetadataForClass(AbstractCollection, 'AbstractCollection', VOID, VOID, [Collection]);
initMetadataForClass(AbstractMutableCollection, 'AbstractMutableCollection', VOID, AbstractCollection, [Collection, MutableIterable]);
initMetadataForClass(IteratorImpl, 'IteratorImpl');
initMetadataForClass(ListIteratorImpl, 'ListIteratorImpl', VOID, IteratorImpl);
initMetadataForClass(AbstractMutableList, 'AbstractMutableList', VOID, AbstractMutableCollection, [Collection, MutableIterable, KtList]);
initMetadataForClass(AbstractMap, 'AbstractMap', VOID, VOID, [KtMap]);
initMetadataForClass(AbstractMutableMap, 'AbstractMutableMap', VOID, AbstractMap, [KtMap]);
initMetadataForClass(AbstractMutableSet, 'AbstractMutableSet', VOID, AbstractMutableCollection, [KtSet, Collection, MutableIterable]);
initMetadataForCompanion(Companion_1);
initMetadataForInterface(RandomAccess, 'RandomAccess');
initMetadataForClass(ArrayList, 'ArrayList', ArrayList_init_$Create$, AbstractMutableList, [Collection, MutableIterable, KtList, RandomAccess]);
initMetadataForClass(HashMap, 'HashMap', HashMap_init_$Create$, AbstractMutableMap, [KtMap]);
initMetadataForClass(HashMapEntrySetBase, 'HashMapEntrySetBase', VOID, AbstractMutableSet, [KtSet, Collection, MutableIterable]);
initMetadataForClass(HashMapEntrySet, 'HashMapEntrySet', VOID, HashMapEntrySetBase);
initMetadataForClass(HashSet, 'HashSet', HashSet_init_$Create$, AbstractMutableSet, [KtSet, Collection, MutableIterable]);
initMetadataForCompanion(Companion_2);
initMetadataForClass(Itr, 'Itr');
initMetadataForClass(KeysItr, 'KeysItr', VOID, Itr);
initMetadataForClass(EntriesItr, 'EntriesItr', VOID, Itr);
initMetadataForClass(EntryRef, 'EntryRef', VOID, VOID, [Entry]);
function containsAllEntries(m) {
  var tmp$ret$0;
  $l$block_0: {
    // Inline function 'kotlin.collections.all' call
    var tmp;
    if (isInterface(m, Collection)) {
      tmp = m.p();
    } else {
      tmp = false;
    }
    if (tmp) {
      tmp$ret$0 = true;
      break $l$block_0;
    }
    var _iterator__ex2g4s = m.g();
    while (_iterator__ex2g4s.h()) {
      var element = _iterator__ex2g4s.i();
      // Inline function 'kotlin.js.unsafeCast' call
      // Inline function 'kotlin.js.asDynamic' call
      var entry = element;
      var tmp_0;
      if (!(entry == null) ? isInterface(entry, Entry) : false) {
        tmp_0 = this.b5(entry);
      } else {
        tmp_0 = false;
      }
      if (!tmp_0) {
        tmp$ret$0 = false;
        break $l$block_0;
      }
    }
    tmp$ret$0 = true;
  }
  return tmp$ret$0;
}
initMetadataForInterface(InternalMap, 'InternalMap');
initMetadataForClass(InternalHashMap, 'InternalHashMap', InternalHashMap_init_$Create$, VOID, [InternalMap]);
initMetadataForClass(LinkedHashMap, 'LinkedHashMap', LinkedHashMap_init_$Create$, HashMap, [KtMap]);
initMetadataForClass(LinkedHashSet, 'LinkedHashSet', LinkedHashSet_init_$Create$, HashSet, [KtSet, Collection, MutableIterable]);
initMetadataForClass(Exception, 'Exception', Exception_init_$Create$, Error);
initMetadataForClass(RuntimeException, 'RuntimeException', RuntimeException_init_$Create$, Exception);
initMetadataForClass(UnsupportedOperationException, 'UnsupportedOperationException', UnsupportedOperationException_init_$Create$, RuntimeException);
initMetadataForClass(IllegalStateException, 'IllegalStateException', IllegalStateException_init_$Create$, RuntimeException);
initMetadataForClass(IllegalArgumentException, 'IllegalArgumentException', IllegalArgumentException_init_$Create$, RuntimeException);
initMetadataForClass(NoSuchElementException, 'NoSuchElementException', NoSuchElementException_init_$Create$, RuntimeException);
initMetadataForClass(IndexOutOfBoundsException, 'IndexOutOfBoundsException', IndexOutOfBoundsException_init_$Create$, RuntimeException);
initMetadataForClass(ArithmeticException, 'ArithmeticException', ArithmeticException_init_$Create$, RuntimeException);
initMetadataForClass(ConcurrentModificationException, 'ConcurrentModificationException', ConcurrentModificationException_init_$Create$, RuntimeException);
initMetadataForClass(NoWhenBranchMatchedException, 'NoWhenBranchMatchedException', NoWhenBranchMatchedException_init_$Create$, RuntimeException);
initMetadataForClass(NullPointerException, 'NullPointerException', NullPointerException_init_$Create$, RuntimeException);
initMetadataForClass(ClassCastException, 'ClassCastException', ClassCastException_init_$Create$, RuntimeException);
initMetadataForClass(KClassImpl, 'KClassImpl');
initMetadataForClass(PrimitiveKClassImpl, 'PrimitiveKClassImpl', VOID, KClassImpl);
initMetadataForObject(NothingKClassImpl, 'NothingKClassImpl', VOID, KClassImpl);
initMetadataForClass(StringBuilder, 'StringBuilder', StringBuilder_init_$Create$_0, VOID, [CharSequence]);
initMetadataForClass(sam$kotlin_Comparator$0, 'sam$kotlin_Comparator$0', VOID, VOID, [Comparator, FunctionAdapter]);
initMetadataForClass(IteratorImpl_0, 'IteratorImpl');
initMetadataForClass(ListIteratorImpl_0, 'ListIteratorImpl', VOID, IteratorImpl_0);
initMetadataForCompanion(Companion_3);
initMetadataForClass(AbstractList, 'AbstractList', VOID, AbstractCollection, [KtList]);
initMetadataForCompanion(Companion_4);
initMetadataForCompanion(Companion_5);
initMetadataForCompanion(Companion_6);
initMetadataForClass(ArrayDeque, 'ArrayDeque', ArrayDeque_init_$Create$, AbstractMutableList);
initMetadataForObject(EmptyList, 'EmptyList', VOID, VOID, [KtList, RandomAccess]);
initMetadataForObject(EmptyIterator, 'EmptyIterator');
initMetadataForInterface(MapWithDefault, 'MapWithDefault', VOID, VOID, [KtMap]);
initMetadataForObject(EmptyMap, 'EmptyMap', VOID, VOID, [KtMap]);
initMetadataForClass(IntIterator, 'IntIterator');
initMetadataForClass(ReversedList$listIterator$1);
initMetadataForClass(ReversedList, 'ReversedList', VOID, AbstractMutableList);
initMetadataForObject(EmptySet, 'EmptySet', VOID, VOID, [KtSet]);
initMetadataForObject(NaturalOrderComparator, 'NaturalOrderComparator', VOID, VOID, [Comparator]);
initMetadataForClass(sam$kotlin_Comparator$0_0, 'sam$kotlin_Comparator$0', VOID, VOID, [Comparator, FunctionAdapter]);
initMetadataForClass(EnumEntriesList, 'EnumEntriesList', VOID, AbstractList, [KtList, RandomAccess]);
initMetadataForCompanion(Companion_7);
initMetadataForClass(IntProgression, 'IntProgression');
initMetadataForClass(IntRange, 'IntRange', VOID, IntProgression);
initMetadataForClass(IntProgressionIterator, 'IntProgressionIterator', VOID, IntIterator);
initMetadataForCompanion(Companion_8);
initMetadataForClass(DelimitedRangesSequence$iterator$1);
initMetadataForClass(DelimitedRangesSequence, 'DelimitedRangesSequence');
initMetadataForClass(Pair, 'Pair');
initMetadataForClass(Triple, 'Triple');
initMetadataForCompanion(Companion_9);
initMetadataForClass(Area, 'Area');
initMetadataForClass(ScanTree, 'ScanTree');
initMetadataForClass(Ship, 'Ship');
initMetadataForClass(Part, 'Part');
initMetadataForClass(Coat, 'Coat');
initMetadataForCompanion(Companion_10);
initMetadataForClass(CosmosAct, 'CosmosAct', VOID, Enum);
initMetadataForClass(CosmosTarget, 'CosmosTarget');
initMetadataForCompanion(Companion_11);
initMetadataForClass(sam$kotlin_Comparator$0_1, 'sam$kotlin_Comparator$0', VOID, VOID, [Comparator, FunctionAdapter]);
initMetadataForClass(CosmosFall, 'CosmosFall');
initMetadataForClass(Box, 'Box');
initMetadataForClass(Shell, 'Shell');
initMetadataForClass(Circle, 'Circle');
initMetadataForClass(Plot, 'Plot');
initMetadataForClass(Arrangement, 'Arrangement', VOID, Enum);
initMetadataForCompanion(Companion_12);
initMetadataForClass(sam$kotlin_Comparator$0_2, 'sam$kotlin_Comparator$0', VOID, VOID, [Comparator, FunctionAdapter]);
initMetadataForClass(sam$kotlin_Comparator$0_3, 'sam$kotlin_Comparator$0', VOID, VOID, [Comparator, FunctionAdapter]);
initMetadataForClass(CosmosPainter, 'CosmosPainter');
initMetadataForCompanion(Companion_13);
initMetadataForClass(CosmosScale, 'CosmosScale', VOID, Enum);
initMetadataForClass(CosmosThing, 'CosmosThing');
initMetadataForClass(Tag, 'Tag');
initMetadataForClass(Door, 'Door');
initMetadataForClass(CosmosPicture, 'CosmosPicture');
initMetadataForClass(Spot, 'Spot');
initMetadataForCompanion(Companion_14);
initMetadataForClass(CosmosStage, 'CosmosStage');
initMetadataForCompanion(Companion_15);
initMetadataForClass(Kind, 'Kind', VOID, Enum);
initMetadataForClass(Roof, 'Roof', VOID, Enum);
initMetadataForClass(Base, 'Base', VOID, Enum);
initMetadataForClass(Design, 'Design');
initMetadataForClass(Look, 'Look');
initMetadataForClass(Ground, 'Ground');
initMetadataForCompanion(Companion_16);
initMetadataForClass(CosmosWorld, 'CosmosWorld');
initMetadataForClass(View, 'View');
initMetadataForClass(CosmosZoom, 'CosmosZoom');
initMetadataForObject(Pixel, 'Pixel');
initMetadataForClass(MapStyle, 'MapStyle', VOID, Enum);
initMetadataForClass(MapElement, 'MapElement');
initMetadataForClass(LayoutKey, 'LayoutKey');
initMetadataForClass(Pending, 'Pending');
initMetadataForClass(sam$kotlin_Comparator$0_4, 'sam$kotlin_Comparator$0', VOID, VOID, [Comparator, FunctionAdapter]);
initMetadataForCompanion(Companion_17);
initMetadataForClass(MapLayout, 'MapLayout');
initMetadataForObject(MapPalette, 'MapPalette');
initMetadataForCompanion(Companion_18);
initMetadataForClass(Position, 'Position');
initMetadataForClass(Leg, 'Leg');
initMetadataForClass(MapTrip, 'MapTrip');
initMetadataForCompanion(Companion_19);
initMetadataForClass(MapCamera, 'MapCamera');
initMetadataForObject(Squarify, 'Squarify');
initMetadataForClass(Disk, 'Disk');
initMetadataForClass(View_0, 'View');
initMetadataForClass(Flight, 'Flight');
initMetadataForClass(Scene, 'Scene');
initMetadataForObject(Math_0, 'Math');
initMetadataForObject(Character, 'Character');
//endregion
function CharSequence() {
}
function Comparable() {
}
function Number_0() {
}
function get_indices(_this__u8e3s4) {
  return new IntRange(0, get_lastIndex(_this__u8e3s4));
}
function contains(_this__u8e3s4, element) {
  return indexOf_0(_this__u8e3s4, element) >= 0;
}
function single(_this__u8e3s4) {
  var tmp;
  switch (_this__u8e3s4.length) {
    case 0:
      throw NoSuchElementException_init_$Create$_0('Array is empty.');
    case 1:
      tmp = _this__u8e3s4[0];
      break;
    default:
      throw IllegalArgumentException_init_$Create$_0('Array has more than one element.');
  }
  return tmp;
}
function indexOf(_this__u8e3s4, element) {
  if (element == null) {
    var inductionVariable = 0;
    var last = _this__u8e3s4.length - 1 | 0;
    if (inductionVariable <= last)
      do {
        var index = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        if (_this__u8e3s4[index] == null) {
          return index;
        }
      }
       while (inductionVariable <= last);
  } else {
    var inductionVariable_0 = 0;
    var last_0 = _this__u8e3s4.length - 1 | 0;
    if (inductionVariable_0 <= last_0)
      do {
        var index_0 = inductionVariable_0;
        inductionVariable_0 = inductionVariable_0 + 1 | 0;
        if (equals(element, _this__u8e3s4[index_0])) {
          return index_0;
        }
      }
       while (inductionVariable_0 <= last_0);
  }
  return -1;
}
function get_lastIndex(_this__u8e3s4) {
  return _this__u8e3s4.length - 1 | 0;
}
function get_lastIndex_0(_this__u8e3s4) {
  return _this__u8e3s4.length - 1 | 0;
}
function indexOf_0(_this__u8e3s4, element) {
  var inductionVariable = 0;
  var last = _this__u8e3s4.length - 1 | 0;
  if (inductionVariable <= last)
    do {
      var index = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      if (element === _this__u8e3s4[index]) {
        return index;
      }
    }
     while (inductionVariable <= last);
  return -1;
}
function joinToString(_this__u8e3s4, separator, prefix, postfix, limit, truncated, transform) {
  separator = separator === VOID ? ', ' : separator;
  prefix = prefix === VOID ? '' : prefix;
  postfix = postfix === VOID ? '' : postfix;
  limit = limit === VOID ? -1 : limit;
  truncated = truncated === VOID ? '...' : truncated;
  transform = transform === VOID ? null : transform;
  return joinTo(_this__u8e3s4, StringBuilder_init_$Create$_0(), separator, prefix, postfix, limit, truncated, transform).toString();
}
function toCollection(_this__u8e3s4, destination) {
  var inductionVariable = 0;
  var last = _this__u8e3s4.length;
  while (inductionVariable < last) {
    var item = _this__u8e3s4[inductionVariable];
    inductionVariable = inductionVariable + 1 | 0;
    destination.e(item);
  }
  return destination;
}
function joinTo(_this__u8e3s4, buffer, separator, prefix, postfix, limit, truncated, transform) {
  separator = separator === VOID ? ', ' : separator;
  prefix = prefix === VOID ? '' : prefix;
  postfix = postfix === VOID ? '' : postfix;
  limit = limit === VOID ? -1 : limit;
  truncated = truncated === VOID ? '...' : truncated;
  transform = transform === VOID ? null : transform;
  buffer.f(prefix);
  var count = 0;
  var inductionVariable = 0;
  var last = _this__u8e3s4.length;
  $l$loop: while (inductionVariable < last) {
    var element = _this__u8e3s4[inductionVariable];
    inductionVariable = inductionVariable + 1 | 0;
    count = count + 1 | 0;
    if (count > 1) {
      buffer.f(separator);
    }
    if (limit < 0 || count <= limit) {
      appendElement(buffer, element, transform);
    } else
      break $l$loop;
  }
  if (limit >= 0 && count > limit) {
    buffer.f(truncated);
  }
  buffer.f(postfix);
  return buffer;
}
function getOrNull(_this__u8e3s4, index) {
  return (0 <= index ? index <= (_this__u8e3s4.length - 1 | 0) : false) ? _this__u8e3s4[index] : null;
}
function joinToString_0(_this__u8e3s4, separator, prefix, postfix, limit, truncated, transform) {
  separator = separator === VOID ? ', ' : separator;
  prefix = prefix === VOID ? '' : prefix;
  postfix = postfix === VOID ? '' : postfix;
  limit = limit === VOID ? -1 : limit;
  truncated = truncated === VOID ? '...' : truncated;
  transform = transform === VOID ? null : transform;
  return joinTo_0(_this__u8e3s4, StringBuilder_init_$Create$_0(), separator, prefix, postfix, limit, truncated, transform).toString();
}
function joinTo_0(_this__u8e3s4, buffer, separator, prefix, postfix, limit, truncated, transform) {
  separator = separator === VOID ? ', ' : separator;
  prefix = prefix === VOID ? '' : prefix;
  postfix = postfix === VOID ? '' : postfix;
  limit = limit === VOID ? -1 : limit;
  truncated = truncated === VOID ? '...' : truncated;
  transform = transform === VOID ? null : transform;
  buffer.f(prefix);
  var count = 0;
  var _iterator__ex2g4s = _this__u8e3s4.g();
  $l$loop: while (_iterator__ex2g4s.h()) {
    var element = _iterator__ex2g4s.i();
    count = count + 1 | 0;
    if (count > 1) {
      buffer.f(separator);
    }
    if (limit < 0 || count <= limit) {
      appendElement(buffer, element, transform);
    } else
      break $l$loop;
  }
  if (limit >= 0 && count > limit) {
    buffer.f(truncated);
  }
  buffer.f(postfix);
  return buffer;
}
function sortedWith(_this__u8e3s4, comparator) {
  if (isInterface(_this__u8e3s4, Collection)) {
    if (_this__u8e3s4.j() <= 1)
      return toList(_this__u8e3s4);
    // Inline function 'kotlin.collections.toTypedArray' call
    var tmp = copyToArray(_this__u8e3s4);
    // Inline function 'kotlin.apply' call
    var this_0 = isArray(tmp) ? tmp : THROW_CCE();
    sortWith(this_0, comparator);
    return asList(this_0);
  }
  // Inline function 'kotlin.apply' call
  var this_1 = toMutableList(_this__u8e3s4);
  sortWith_0(this_1, comparator);
  return this_1;
}
function drop(_this__u8e3s4, n) {
  // Inline function 'kotlin.require' call
  if (!(n >= 0)) {
    var message = 'Requested element count ' + n + ' is less than zero.';
    throw IllegalArgumentException_init_$Create$_0(toString_1(message));
  }
  if (n === 0)
    return toList(_this__u8e3s4);
  var list;
  if (isInterface(_this__u8e3s4, Collection)) {
    var resultSize = _this__u8e3s4.j() - n | 0;
    if (resultSize <= 0)
      return emptyList();
    if (resultSize === 1)
      return listOf(last_0(_this__u8e3s4));
    list = ArrayList_init_$Create$_0(resultSize);
    if (isInterface(_this__u8e3s4, KtList)) {
      if (isInterface(_this__u8e3s4, RandomAccess)) {
        var inductionVariable = n;
        var last = _this__u8e3s4.j();
        if (inductionVariable < last)
          do {
            var index = inductionVariable;
            inductionVariable = inductionVariable + 1 | 0;
            list.e(_this__u8e3s4.o(index));
          }
           while (inductionVariable < last);
      } else {
        // Inline function 'kotlin.collections.iterator' call
        var _iterator__ex2g4s = _this__u8e3s4.k(n);
        while (_iterator__ex2g4s.h()) {
          var item = _iterator__ex2g4s.i();
          list.e(item);
        }
      }
      return list;
    }
  } else {
    list = ArrayList_init_$Create$();
  }
  var count = 0;
  var _iterator__ex2g4s_0 = _this__u8e3s4.g();
  while (_iterator__ex2g4s_0.h()) {
    var item_0 = _iterator__ex2g4s_0.i();
    if (count >= n)
      list.e(item_0);
    else {
      count = count + 1 | 0;
    }
  }
  return optimizeReadOnlyList(list);
}
function take(_this__u8e3s4, n) {
  // Inline function 'kotlin.require' call
  if (!(n >= 0)) {
    var message = 'Requested element count ' + n + ' is less than zero.';
    throw IllegalArgumentException_init_$Create$_0(toString_1(message));
  }
  if (n === 0)
    return emptyList();
  if (isInterface(_this__u8e3s4, Collection)) {
    if (n >= _this__u8e3s4.j())
      return toList(_this__u8e3s4);
    if (n === 1)
      return listOf(first(_this__u8e3s4));
  }
  var count = 0;
  var list = ArrayList_init_$Create$_0(n);
  var _iterator__ex2g4s = _this__u8e3s4.g();
  $l$loop: while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    list.e(item);
    count = count + 1 | 0;
    if (count === n)
      break $l$loop;
  }
  return optimizeReadOnlyList(list);
}
function toSet(_this__u8e3s4) {
  if (isInterface(_this__u8e3s4, Collection)) {
    var tmp;
    switch (_this__u8e3s4.j()) {
      case 0:
        tmp = emptySet();
        break;
      case 1:
        var tmp_0;
        if (isInterface(_this__u8e3s4, KtList)) {
          tmp_0 = _this__u8e3s4.o(0);
        } else {
          tmp_0 = _this__u8e3s4.g().i();
        }

        tmp = setOf(tmp_0);
        break;
      default:
        tmp = toCollection_0(_this__u8e3s4, LinkedHashSet_init_$Create$_1(mapCapacity(_this__u8e3s4.j())));
        break;
    }
    return tmp;
  }
  return optimizeReadOnlySet(toCollection_0(_this__u8e3s4, LinkedHashSet_init_$Create$()));
}
function firstOrNull(_this__u8e3s4) {
  return _this__u8e3s4.p() ? null : _this__u8e3s4.o(0);
}
function sum(_this__u8e3s4) {
  var sum = 0.0;
  var _iterator__ex2g4s = _this__u8e3s4.g();
  while (_iterator__ex2g4s.h()) {
    var element = _iterator__ex2g4s.i();
    sum = sum + element;
  }
  return sum;
}
function zip(_this__u8e3s4, other) {
  // Inline function 'kotlin.collections.zip' call
  var first = _this__u8e3s4.g();
  var second = other.g();
  var tmp0 = collectionSizeOrDefault(_this__u8e3s4, 10);
  // Inline function 'kotlin.comparisons.minOf' call
  var b = collectionSizeOrDefault(other, 10);
  var tmp$ret$1 = Math.min(tmp0, b);
  var list = ArrayList_init_$Create$_0(tmp$ret$1);
  while (first.h() && second.h()) {
    var tmp0_0 = first.i();
    var t2 = second.i();
    var tmp$ret$2 = to(tmp0_0, t2);
    list.e(tmp$ret$2);
  }
  return list;
}
function last(_this__u8e3s4) {
  if (_this__u8e3s4.p())
    throw NoSuchElementException_init_$Create$_0('List is empty.');
  return _this__u8e3s4.o(get_lastIndex_1(_this__u8e3s4));
}
function sum_0(_this__u8e3s4) {
  var sum = 0;
  var _iterator__ex2g4s = _this__u8e3s4.g();
  while (_iterator__ex2g4s.h()) {
    var element = _iterator__ex2g4s.i();
    sum = sum + element | 0;
  }
  return sum;
}
function toIntArray(_this__u8e3s4) {
  var result = new Int32Array(_this__u8e3s4.j());
  var index = 0;
  var _iterator__ex2g4s = _this__u8e3s4.g();
  while (_iterator__ex2g4s.h()) {
    var element = _iterator__ex2g4s.i();
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    result[_unary__edvuaz] = element;
  }
  return result;
}
function toList(_this__u8e3s4) {
  if (isInterface(_this__u8e3s4, Collection)) {
    var tmp;
    switch (_this__u8e3s4.j()) {
      case 0:
        tmp = emptyList();
        break;
      case 1:
        var tmp_0;
        if (isInterface(_this__u8e3s4, KtList)) {
          tmp_0 = _this__u8e3s4.o(0);
        } else {
          tmp_0 = _this__u8e3s4.g().i();
        }

        tmp = listOf(tmp_0);
        break;
      default:
        tmp = toMutableList_0(_this__u8e3s4);
        break;
    }
    return tmp;
  }
  return optimizeReadOnlyList(toMutableList(_this__u8e3s4));
}
function toMutableList(_this__u8e3s4) {
  if (isInterface(_this__u8e3s4, Collection))
    return toMutableList_0(_this__u8e3s4);
  return toCollection_0(_this__u8e3s4, ArrayList_init_$Create$());
}
function last_0(_this__u8e3s4) {
  if (isInterface(_this__u8e3s4, KtList))
    return last(_this__u8e3s4);
  else {
    var iterator = _this__u8e3s4.g();
    if (!iterator.h())
      throw NoSuchElementException_init_$Create$_0('Collection is empty.');
    var last_0 = iterator.i();
    while (iterator.h())
      last_0 = iterator.i();
    return last_0;
  }
}
function first(_this__u8e3s4) {
  if (isInterface(_this__u8e3s4, KtList))
    return first_0(_this__u8e3s4);
  else {
    var iterator = _this__u8e3s4.g();
    if (!iterator.h())
      throw NoSuchElementException_init_$Create$_0('Collection is empty.');
    return iterator.i();
  }
}
function toCollection_0(_this__u8e3s4, destination) {
  var _iterator__ex2g4s = _this__u8e3s4.g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    destination.e(item);
  }
  return destination;
}
function toMutableList_0(_this__u8e3s4) {
  return ArrayList_init_$Create$_1(_this__u8e3s4);
}
function first_0(_this__u8e3s4) {
  if (_this__u8e3s4.p())
    throw NoSuchElementException_init_$Create$_0('List is empty.');
  return _this__u8e3s4.o(0);
}
function until(_this__u8e3s4, to) {
  if (to <= -2147483648)
    return Companion_getInstance_7().q_1;
  return numberRangeToNumber(_this__u8e3s4, to - 1 | 0);
}
function downTo(_this__u8e3s4, to) {
  return Companion_instance_8.r(_this__u8e3s4, to, -1);
}
function step(_this__u8e3s4, step) {
  checkStepIsPositive(step > 0, step);
  return Companion_instance_8.r(_this__u8e3s4.s_1, _this__u8e3s4.t_1, _this__u8e3s4.u_1 > 0 ? step : -step | 0);
}
function coerceAtMost(_this__u8e3s4, maximumValue) {
  return _this__u8e3s4 > maximumValue ? maximumValue : _this__u8e3s4;
}
function coerceIn(_this__u8e3s4, minimumValue, maximumValue) {
  if (minimumValue > maximumValue)
    throw IllegalArgumentException_init_$Create$_0('Cannot coerce value to an empty range: maximum ' + maximumValue + ' is less than minimum ' + minimumValue + '.');
  if (_this__u8e3s4 < minimumValue)
    return minimumValue;
  if (_this__u8e3s4 > maximumValue)
    return maximumValue;
  return _this__u8e3s4;
}
function coerceAtLeast(_this__u8e3s4, minimumValue) {
  return _this__u8e3s4 < minimumValue ? minimumValue : _this__u8e3s4;
}
function asIterable(_this__u8e3s4) {
  // Inline function 'kotlin.collections.Iterable' call
  return new asIterable$$inlined$Iterable$1(_this__u8e3s4);
}
function asIterable$$inlined$Iterable$1($this_asIterable) {
  this.v_1 = $this_asIterable;
}
protoOf(asIterable$$inlined$Iterable$1).g = function () {
  return this.v_1.g();
};
function minus(_this__u8e3s4, elements) {
  var other = convertToListIfNotCollection(elements);
  if (other.p())
    return toSet(_this__u8e3s4);
  if (isInterface(other, KtSet)) {
    // Inline function 'kotlin.collections.filterNotTo' call
    var destination = LinkedHashSet_init_$Create$();
    var _iterator__ex2g4s = _this__u8e3s4.g();
    while (_iterator__ex2g4s.h()) {
      var element = _iterator__ex2g4s.i();
      if (!other.w(element)) {
        destination.e(element);
      }
    }
    return destination;
  }
  var result = LinkedHashSet_init_$Create$_0(_this__u8e3s4);
  result.x(other);
  return result;
}
function _Char___init__impl__6a9atx(value) {
  return value;
}
function _get_value__a43j40($this) {
  return $this;
}
function Char__compareTo_impl_ypi4mb($this, other) {
  return _get_value__a43j40($this) - _get_value__a43j40(other) | 0;
}
function Char__toInt_impl_vasixd($this) {
  return _get_value__a43j40($this);
}
function toString($this) {
  // Inline function 'kotlin.js.unsafeCast' call
  return String.fromCharCode(_get_value__a43j40($this));
}
function Char() {
}
function KtList() {
}
function Collection() {
}
function Entry() {
}
function KtMap() {
}
function KtSet() {
}
function MutableIterable() {
}
function Companion() {
}
var Companion_instance;
function Companion_getInstance() {
  return Companion_instance;
}
function Enum(name, ordinal) {
  this.f1_1 = name;
  this.g1_1 = ordinal;
}
protoOf(Enum).h1 = function (other) {
  return compareTo(this.g1_1, other.g1_1);
};
protoOf(Enum).d = function (other) {
  return this.h1(other instanceof Enum ? other : THROW_CCE());
};
protoOf(Enum).equals = function (other) {
  return this === other;
};
protoOf(Enum).hashCode = function () {
  return identityHashCode(this);
};
protoOf(Enum).toString = function () {
  return this.f1_1;
};
function toString_0(_this__u8e3s4) {
  var tmp1_elvis_lhs = _this__u8e3s4 == null ? null : toString_1(_this__u8e3s4);
  return tmp1_elvis_lhs == null ? 'null' : tmp1_elvis_lhs;
}
function Companion_0() {
  Companion_instance_0 = this;
  this.i1_1 = new Long(0, -2147483648);
  this.j1_1 = new Long(-1, 2147483647);
  this.k1_1 = 8;
  this.l1_1 = 64;
}
var Companion_instance_0;
function Companion_getInstance_0() {
  if (Companion_instance_0 == null)
    new Companion_0();
  return Companion_instance_0;
}
function Long(low, high) {
  Companion_getInstance_0();
  Number_0.call(this);
  this.m1_1 = low;
  this.n1_1 = high;
}
protoOf(Long).o1 = function (other) {
  return compare(this, other);
};
protoOf(Long).d = function (other) {
  return this.o1(other instanceof Long ? other : THROW_CCE());
};
protoOf(Long).toString = function () {
  return toStringImpl(this, 10);
};
protoOf(Long).equals = function (other) {
  var tmp;
  if (other instanceof Long) {
    tmp = equalsLong(this, other);
  } else {
    tmp = false;
  }
  return tmp;
};
protoOf(Long).hashCode = function () {
  return hashCode(this);
};
protoOf(Long).valueOf = function () {
  return toNumber(this);
};
function abs(_this__u8e3s4) {
  var tmp;
  // Inline function 'kotlin.js.internal.isNegative' call
  if (_this__u8e3s4 < 0) {
    // Inline function 'kotlin.js.internal.unaryMinus' call
    // Inline function 'kotlin.js.unsafeCast' call
    // Inline function 'kotlin.js.asDynamic' call
    tmp = -_this__u8e3s4;
  } else {
    tmp = _this__u8e3s4;
  }
  return tmp;
}
function FunctionAdapter() {
}
function booleanArray(size) {
  var tmp0 = 'BooleanArray';
  // Inline function 'withType' call
  var array = fillArrayVal(Array(size), false);
  array.$type$ = tmp0;
  // Inline function 'kotlin.js.unsafeCast' call
  return array;
}
function fillArrayVal(array, initValue) {
  var inductionVariable = 0;
  var last = array.length - 1 | 0;
  if (inductionVariable <= last)
    do {
      var i = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      array[i] = initValue;
    }
     while (!(i === last));
  return array;
}
function longArray(size) {
  var tmp0 = 'LongArray';
  // Inline function 'withType' call
  var array = fillArrayVal(Array(size), new Long(0, 0));
  array.$type$ = tmp0;
  // Inline function 'kotlin.js.unsafeCast' call
  return array;
}
function charArrayOf(arr) {
  var tmp0 = 'CharArray';
  // Inline function 'withType' call
  var array = new Uint16Array(arr);
  array.$type$ = tmp0;
  // Inline function 'kotlin.js.unsafeCast' call
  return array;
}
function get_buf() {
  _init_properties_bitUtils_kt__nfcg4k();
  return buf;
}
var buf;
function get_bufFloat64() {
  _init_properties_bitUtils_kt__nfcg4k();
  return bufFloat64;
}
var bufFloat64;
var bufFloat32;
function get_bufInt32() {
  _init_properties_bitUtils_kt__nfcg4k();
  return bufInt32;
}
var bufInt32;
function get_lowIndex() {
  _init_properties_bitUtils_kt__nfcg4k();
  return lowIndex;
}
var lowIndex;
function get_highIndex() {
  _init_properties_bitUtils_kt__nfcg4k();
  return highIndex;
}
var highIndex;
function getNumberHashCode(obj) {
  _init_properties_bitUtils_kt__nfcg4k();
  // Inline function 'kotlin.js.jsBitwiseOr' call
  // Inline function 'kotlin.js.unsafeCast' call
  // Inline function 'kotlin.js.asDynamic' call
  if ((obj | 0) === obj) {
    return numberToInt(obj);
  }
  get_bufFloat64()[0] = obj;
  return imul_0(get_bufInt32()[get_highIndex()], 31) + get_bufInt32()[get_lowIndex()] | 0;
}
var properties_initialized_bitUtils_kt_i2bo3e;
function _init_properties_bitUtils_kt__nfcg4k() {
  if (!properties_initialized_bitUtils_kt_i2bo3e) {
    properties_initialized_bitUtils_kt_i2bo3e = true;
    buf = new ArrayBuffer(8);
    // Inline function 'kotlin.js.unsafeCast' call
    // Inline function 'kotlin.js.asDynamic' call
    bufFloat64 = new Float64Array(get_buf());
    // Inline function 'kotlin.js.unsafeCast' call
    // Inline function 'kotlin.js.asDynamic' call
    bufFloat32 = new Float32Array(get_buf());
    // Inline function 'kotlin.js.unsafeCast' call
    // Inline function 'kotlin.js.asDynamic' call
    bufInt32 = new Int32Array(get_buf());
    // Inline function 'kotlin.run' call
    get_bufFloat64()[0] = -1.0;
    lowIndex = !(get_bufInt32()[0] === 0) ? 1 : 0;
    highIndex = 1 - get_lowIndex() | 0;
  }
}
function get_ZERO() {
  _init_properties_boxedLong_kt__v24qrw();
  return ZERO;
}
var ZERO;
function get_ONE() {
  _init_properties_boxedLong_kt__v24qrw();
  return ONE;
}
var ONE;
function get_NEG_ONE() {
  _init_properties_boxedLong_kt__v24qrw();
  return NEG_ONE;
}
var NEG_ONE;
function get_MAX_VALUE() {
  _init_properties_boxedLong_kt__v24qrw();
  return MAX_VALUE;
}
var MAX_VALUE;
function get_MIN_VALUE() {
  _init_properties_boxedLong_kt__v24qrw();
  return MIN_VALUE;
}
var MIN_VALUE;
function get_TWO_PWR_24_() {
  _init_properties_boxedLong_kt__v24qrw();
  return TWO_PWR_24_;
}
var TWO_PWR_24_;
var longArrayClass;
function compare(_this__u8e3s4, other) {
  _init_properties_boxedLong_kt__v24qrw();
  if (equalsLong(_this__u8e3s4, other)) {
    return 0;
  }
  var thisNeg = isNegative(_this__u8e3s4);
  var otherNeg = isNegative(other);
  return thisNeg && !otherNeg ? -1 : !thisNeg && otherNeg ? 1 : isNegative(subtract(_this__u8e3s4, other)) ? -1 : 1;
}
function convertToInt(_this__u8e3s4) {
  _init_properties_boxedLong_kt__v24qrw();
  return _this__u8e3s4.m1_1;
}
function toNumber(_this__u8e3s4) {
  _init_properties_boxedLong_kt__v24qrw();
  return _this__u8e3s4.n1_1 * 4.294967296E9 + getLowBitsUnsigned(_this__u8e3s4);
}
function toStringImpl(_this__u8e3s4, radix) {
  _init_properties_boxedLong_kt__v24qrw();
  if (isZero(_this__u8e3s4)) {
    return '0';
  }
  if (isNegative(_this__u8e3s4)) {
    if (equalsLong(_this__u8e3s4, get_MIN_VALUE())) {
      var radixLong = fromInt(radix);
      var div = divide(_this__u8e3s4, radixLong);
      var rem = convertToInt(subtract(multiply(div, radixLong), _this__u8e3s4));
      var tmp = toStringImpl(div, radix);
      // Inline function 'kotlin.js.asDynamic' call
      // Inline function 'kotlin.js.unsafeCast' call
      return tmp + rem.toString(radix);
    } else {
      return '-' + toStringImpl(negate(_this__u8e3s4), radix);
    }
  }
  var digitsPerTime = radix === 2 ? 31 : radix <= 10 ? 9 : radix <= 21 ? 7 : radix <= 35 ? 6 : 5;
  var radixToPower = fromNumber(Math.pow(radix, digitsPerTime));
  var rem_0 = _this__u8e3s4;
  var result = '';
  while (true) {
    var remDiv = divide(rem_0, radixToPower);
    var intval = convertToInt(subtract(rem_0, multiply(remDiv, radixToPower)));
    // Inline function 'kotlin.js.asDynamic' call
    // Inline function 'kotlin.js.unsafeCast' call
    var digits = intval.toString(radix);
    rem_0 = remDiv;
    if (isZero(rem_0)) {
      return digits + result;
    } else {
      while (digits.length < digitsPerTime) {
        digits = '0' + digits;
      }
      result = digits + result;
    }
  }
}
function equalsLong(_this__u8e3s4, other) {
  _init_properties_boxedLong_kt__v24qrw();
  return _this__u8e3s4.n1_1 === other.n1_1 && _this__u8e3s4.m1_1 === other.m1_1;
}
function hashCode(l) {
  _init_properties_boxedLong_kt__v24qrw();
  return l.m1_1 ^ l.n1_1;
}
function fromInt(value) {
  _init_properties_boxedLong_kt__v24qrw();
  return new Long(value, value < 0 ? -1 : 0);
}
function isNegative(_this__u8e3s4) {
  _init_properties_boxedLong_kt__v24qrw();
  return _this__u8e3s4.n1_1 < 0;
}
function subtract(_this__u8e3s4, other) {
  _init_properties_boxedLong_kt__v24qrw();
  return add(_this__u8e3s4, negate(other));
}
function getLowBitsUnsigned(_this__u8e3s4) {
  _init_properties_boxedLong_kt__v24qrw();
  return _this__u8e3s4.m1_1 >= 0 ? _this__u8e3s4.m1_1 : 4.294967296E9 + _this__u8e3s4.m1_1;
}
function isZero(_this__u8e3s4) {
  _init_properties_boxedLong_kt__v24qrw();
  return _this__u8e3s4.n1_1 === 0 && _this__u8e3s4.m1_1 === 0;
}
function multiply(_this__u8e3s4, other) {
  _init_properties_boxedLong_kt__v24qrw();
  if (isZero(_this__u8e3s4)) {
    return get_ZERO();
  } else if (isZero(other)) {
    return get_ZERO();
  }
  if (equalsLong(_this__u8e3s4, get_MIN_VALUE())) {
    return isOdd(other) ? get_MIN_VALUE() : get_ZERO();
  } else if (equalsLong(other, get_MIN_VALUE())) {
    return isOdd(_this__u8e3s4) ? get_MIN_VALUE() : get_ZERO();
  }
  if (isNegative(_this__u8e3s4)) {
    var tmp;
    if (isNegative(other)) {
      tmp = multiply(negate(_this__u8e3s4), negate(other));
    } else {
      tmp = negate(multiply(negate(_this__u8e3s4), other));
    }
    return tmp;
  } else if (isNegative(other)) {
    return negate(multiply(_this__u8e3s4, negate(other)));
  }
  if (lessThan(_this__u8e3s4, get_TWO_PWR_24_()) && lessThan(other, get_TWO_PWR_24_())) {
    return fromNumber(toNumber(_this__u8e3s4) * toNumber(other));
  }
  var a48 = _this__u8e3s4.n1_1 >>> 16 | 0;
  var a32 = _this__u8e3s4.n1_1 & 65535;
  var a16 = _this__u8e3s4.m1_1 >>> 16 | 0;
  var a00 = _this__u8e3s4.m1_1 & 65535;
  var b48 = other.n1_1 >>> 16 | 0;
  var b32 = other.n1_1 & 65535;
  var b16 = other.m1_1 >>> 16 | 0;
  var b00 = other.m1_1 & 65535;
  var c48 = 0;
  var c32 = 0;
  var c16 = 0;
  var c00 = 0;
  c00 = c00 + imul_0(a00, b00) | 0;
  c16 = c16 + (c00 >>> 16 | 0) | 0;
  c00 = c00 & 65535;
  c16 = c16 + imul_0(a16, b00) | 0;
  c32 = c32 + (c16 >>> 16 | 0) | 0;
  c16 = c16 & 65535;
  c16 = c16 + imul_0(a00, b16) | 0;
  c32 = c32 + (c16 >>> 16 | 0) | 0;
  c16 = c16 & 65535;
  c32 = c32 + imul_0(a32, b00) | 0;
  c48 = c48 + (c32 >>> 16 | 0) | 0;
  c32 = c32 & 65535;
  c32 = c32 + imul_0(a16, b16) | 0;
  c48 = c48 + (c32 >>> 16 | 0) | 0;
  c32 = c32 & 65535;
  c32 = c32 + imul_0(a00, b32) | 0;
  c48 = c48 + (c32 >>> 16 | 0) | 0;
  c32 = c32 & 65535;
  c48 = c48 + (((imul_0(a48, b00) + imul_0(a32, b16) | 0) + imul_0(a16, b32) | 0) + imul_0(a00, b48) | 0) | 0;
  c48 = c48 & 65535;
  return new Long(c16 << 16 | c00, c48 << 16 | c32);
}
function negate(_this__u8e3s4) {
  _init_properties_boxedLong_kt__v24qrw();
  return add(invert(_this__u8e3s4), new Long(1, 0));
}
function fromNumber(value) {
  _init_properties_boxedLong_kt__v24qrw();
  if (isNaN_0(value)) {
    return get_ZERO();
  } else if (value <= -9.223372036854776E18) {
    return get_MIN_VALUE();
  } else if (value + 1 >= 9.223372036854776E18) {
    return get_MAX_VALUE();
  } else if (value < 0) {
    return negate(fromNumber(-value));
  } else {
    var twoPwr32 = 4.294967296E9;
    // Inline function 'kotlin.js.jsBitwiseOr' call
    var tmp = value % twoPwr32 | 0;
    // Inline function 'kotlin.js.jsBitwiseOr' call
    var tmp$ret$1 = value / twoPwr32 | 0;
    return new Long(tmp, tmp$ret$1);
  }
}
function add(_this__u8e3s4, other) {
  _init_properties_boxedLong_kt__v24qrw();
  var a48 = _this__u8e3s4.n1_1 >>> 16 | 0;
  var a32 = _this__u8e3s4.n1_1 & 65535;
  var a16 = _this__u8e3s4.m1_1 >>> 16 | 0;
  var a00 = _this__u8e3s4.m1_1 & 65535;
  var b48 = other.n1_1 >>> 16 | 0;
  var b32 = other.n1_1 & 65535;
  var b16 = other.m1_1 >>> 16 | 0;
  var b00 = other.m1_1 & 65535;
  var c48 = 0;
  var c32 = 0;
  var c16 = 0;
  var c00 = 0;
  c00 = c00 + (a00 + b00 | 0) | 0;
  c16 = c16 + (c00 >>> 16 | 0) | 0;
  c00 = c00 & 65535;
  c16 = c16 + (a16 + b16 | 0) | 0;
  c32 = c32 + (c16 >>> 16 | 0) | 0;
  c16 = c16 & 65535;
  c32 = c32 + (a32 + b32 | 0) | 0;
  c48 = c48 + (c32 >>> 16 | 0) | 0;
  c32 = c32 & 65535;
  c48 = c48 + (a48 + b48 | 0) | 0;
  c48 = c48 & 65535;
  return new Long(c16 << 16 | c00, c48 << 16 | c32);
}
function isOdd(_this__u8e3s4) {
  _init_properties_boxedLong_kt__v24qrw();
  return (_this__u8e3s4.m1_1 & 1) === 1;
}
function lessThan(_this__u8e3s4, other) {
  _init_properties_boxedLong_kt__v24qrw();
  return compare(_this__u8e3s4, other) < 0;
}
function invert(_this__u8e3s4) {
  _init_properties_boxedLong_kt__v24qrw();
  return new Long(~_this__u8e3s4.m1_1, ~_this__u8e3s4.n1_1);
}
function divide(_this__u8e3s4, other) {
  _init_properties_boxedLong_kt__v24qrw();
  if (isZero(other)) {
    throw Exception_init_$Create$_0('division by zero');
  } else if (isZero(_this__u8e3s4)) {
    return get_ZERO();
  }
  if (equalsLong(_this__u8e3s4, get_MIN_VALUE())) {
    if (equalsLong(other, get_ONE()) || equalsLong(other, get_NEG_ONE())) {
      return get_MIN_VALUE();
    } else if (equalsLong(other, get_MIN_VALUE())) {
      return get_ONE();
    } else {
      var halfThis = shiftRight(_this__u8e3s4, 1);
      var approx = shiftLeft(divide(halfThis, other), 1);
      if (equalsLong(approx, get_ZERO())) {
        return isNegative(other) ? get_ONE() : get_NEG_ONE();
      } else {
        var rem = subtract(_this__u8e3s4, multiply(other, approx));
        return add(approx, divide(rem, other));
      }
    }
  } else if (equalsLong(other, get_MIN_VALUE())) {
    return get_ZERO();
  }
  if (isNegative(_this__u8e3s4)) {
    var tmp;
    if (isNegative(other)) {
      tmp = divide(negate(_this__u8e3s4), negate(other));
    } else {
      tmp = negate(divide(negate(_this__u8e3s4), other));
    }
    return tmp;
  } else if (isNegative(other)) {
    return negate(divide(_this__u8e3s4, negate(other)));
  }
  var res = get_ZERO();
  var rem_0 = _this__u8e3s4;
  while (greaterThanOrEqual(rem_0, other)) {
    var approxDouble = toNumber(rem_0) / toNumber(other);
    var approx2 = Math.max(1.0, Math.floor(approxDouble));
    var log2 = Math.ceil(Math.log(approx2) / Math.LN2);
    var delta = log2 <= 48 ? 1.0 : Math.pow(2.0, log2 - 48);
    var approxRes = fromNumber(approx2);
    var approxRem = multiply(approxRes, other);
    while (isNegative(approxRem) || greaterThan(approxRem, rem_0)) {
      approx2 = approx2 - delta;
      approxRes = fromNumber(approx2);
      approxRem = multiply(approxRes, other);
    }
    if (isZero(approxRes)) {
      approxRes = get_ONE();
    }
    res = add(res, approxRes);
    rem_0 = subtract(rem_0, approxRem);
  }
  return res;
}
function shiftRight(_this__u8e3s4, numBits) {
  _init_properties_boxedLong_kt__v24qrw();
  var numBits_0 = numBits & 63;
  if (numBits_0 === 0) {
    return _this__u8e3s4;
  } else {
    if (numBits_0 < 32) {
      return new Long(_this__u8e3s4.m1_1 >>> numBits_0 | 0 | _this__u8e3s4.n1_1 << (32 - numBits_0 | 0), _this__u8e3s4.n1_1 >> numBits_0);
    } else {
      return new Long(_this__u8e3s4.n1_1 >> (numBits_0 - 32 | 0), _this__u8e3s4.n1_1 >= 0 ? 0 : -1);
    }
  }
}
function shiftLeft(_this__u8e3s4, numBits) {
  _init_properties_boxedLong_kt__v24qrw();
  var numBits_0 = numBits & 63;
  if (numBits_0 === 0) {
    return _this__u8e3s4;
  } else {
    if (numBits_0 < 32) {
      return new Long(_this__u8e3s4.m1_1 << numBits_0, _this__u8e3s4.n1_1 << numBits_0 | (_this__u8e3s4.m1_1 >>> (32 - numBits_0 | 0) | 0));
    } else {
      return new Long(0, _this__u8e3s4.m1_1 << (numBits_0 - 32 | 0));
    }
  }
}
function greaterThan(_this__u8e3s4, other) {
  _init_properties_boxedLong_kt__v24qrw();
  return compare(_this__u8e3s4, other) > 0;
}
function greaterThanOrEqual(_this__u8e3s4, other) {
  _init_properties_boxedLong_kt__v24qrw();
  return compare(_this__u8e3s4, other) >= 0;
}
function numberToLong(a) {
  _init_properties_boxedLong_kt__v24qrw();
  var tmp;
  if (a instanceof Long) {
    tmp = a;
  } else {
    tmp = fromNumber(a);
  }
  return tmp;
}
function isLongArray(a) {
  _init_properties_boxedLong_kt__v24qrw();
  return isJsArray(a) && a.$type$ === 'LongArray';
}
function longArrayClass$lambda(it) {
  _init_properties_boxedLong_kt__v24qrw();
  return !(it == null) ? isLongArray(it) : false;
}
var properties_initialized_boxedLong_kt_lfwt2;
function _init_properties_boxedLong_kt__v24qrw() {
  if (!properties_initialized_boxedLong_kt_lfwt2) {
    properties_initialized_boxedLong_kt_lfwt2 = true;
    ZERO = fromInt(0);
    ONE = fromInt(1);
    NEG_ONE = fromInt(-1);
    MAX_VALUE = new Long(-1, 2147483647);
    MIN_VALUE = new Long(0, -2147483648);
    TWO_PWR_24_ = fromInt(16777216);
    // Inline function 'kotlin.js.unsafeCast' call
    var tmp = Array;
    longArrayClass = new PrimitiveKClassImpl(tmp, 'LongArray', longArrayClass$lambda);
  }
}
function charSequenceGet(a, index) {
  var tmp;
  if (isString(a)) {
    tmp = charCodeAt(a, index);
  } else {
    tmp = a.b(index);
  }
  return tmp;
}
function isString(a) {
  return typeof a === 'string';
}
function charCodeAt(_this__u8e3s4, index) {
  // Inline function 'kotlin.js.asDynamic' call
  return _this__u8e3s4.charCodeAt(index);
}
function charSequenceLength(a) {
  var tmp;
  if (isString(a)) {
    // Inline function 'kotlin.js.asDynamic' call
    // Inline function 'kotlin.js.unsafeCast' call
    tmp = a.length;
  } else {
    tmp = a.a();
  }
  return tmp;
}
function charSequenceSubSequence(a, startIndex, endIndex) {
  var tmp;
  if (isString(a)) {
    tmp = substring(a, startIndex, endIndex);
  } else {
    tmp = a.c(startIndex, endIndex);
  }
  return tmp;
}
function arrayToString(array) {
  return joinToString(array, ', ', '[', ']', VOID, VOID, arrayToString$lambda);
}
function contentEqualsInternal(_this__u8e3s4, other) {
  // Inline function 'kotlin.js.asDynamic' call
  var a = _this__u8e3s4;
  // Inline function 'kotlin.js.asDynamic' call
  var b = other;
  if (a === b)
    return true;
  if (a == null || b == null || !isArrayish(b) || a.length != b.length)
    return false;
  var inductionVariable = 0;
  var last = a.length;
  if (inductionVariable < last)
    do {
      var i = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      if (!equals(a[i], b[i])) {
        return false;
      }
    }
     while (inductionVariable < last);
  return true;
}
function contentHashCodeInternal(_this__u8e3s4) {
  // Inline function 'kotlin.js.asDynamic' call
  var a = _this__u8e3s4;
  if (a == null)
    return 0;
  var result = 1;
  var inductionVariable = 0;
  var last = a.length;
  if (inductionVariable < last)
    do {
      var i = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      result = imul_0(result, 31) + hashCode_0(a[i]) | 0;
    }
     while (inductionVariable < last);
  return result;
}
function arrayToString$lambda(it) {
  return toString_1(it);
}
function compareTo(a, b) {
  var tmp;
  switch (typeof a) {
    case 'number':
      var tmp_0;
      if (typeof b === 'number') {
        tmp_0 = doubleCompareTo(a, b);
      } else {
        if (b instanceof Long) {
          tmp_0 = doubleCompareTo(a, toNumber(b));
        } else {
          tmp_0 = primitiveCompareTo(a, b);
        }
      }

      tmp = tmp_0;
      break;
    case 'string':
    case 'boolean':
    case 'bigint':
      tmp = primitiveCompareTo(a, b);
      break;
    default:
      tmp = compareToDoNotIntrinsicify(a, b);
      break;
  }
  return tmp;
}
function doubleCompareTo(a, b) {
  var tmp;
  if (a < b) {
    tmp = -1;
  } else if (a > b) {
    tmp = 1;
  } else if (a === b) {
    var tmp_0;
    if (a !== 0) {
      tmp_0 = 0;
    } else {
      // Inline function 'kotlin.js.asDynamic' call
      var ia = 1 / a;
      var tmp_1;
      // Inline function 'kotlin.js.asDynamic' call
      if (ia === 1 / b) {
        tmp_1 = 0;
      } else {
        if (ia < 0) {
          tmp_1 = -1;
        } else {
          tmp_1 = 1;
        }
      }
      tmp_0 = tmp_1;
    }
    tmp = tmp_0;
  } else if (a !== a) {
    tmp = b !== b ? 0 : 1;
  } else {
    tmp = -1;
  }
  return tmp;
}
function primitiveCompareTo(a, b) {
  return a < b ? -1 : a > b ? 1 : 0;
}
function compareToDoNotIntrinsicify(a, b) {
  return a.d(b);
}
function identityHashCode(obj) {
  return getObjectHashCode(obj);
}
function getObjectHashCode(obj) {
  // Inline function 'kotlin.js.jsIn' call
  if (!('kotlinHashCodeValue$' in obj)) {
    var hash = calculateRandomHash();
    var descriptor = new Object();
    descriptor.value = hash;
    descriptor.enumerable = false;
    Object.defineProperty(obj, 'kotlinHashCodeValue$', descriptor);
  }
  // Inline function 'kotlin.js.unsafeCast' call
  return obj['kotlinHashCodeValue$'];
}
function calculateRandomHash() {
  // Inline function 'kotlin.js.jsBitwiseOr' call
  return Math.random() * 4.294967296E9 | 0;
}
function toString_1(o) {
  var tmp;
  if (o == null) {
    tmp = 'null';
  } else if (isArrayish(o)) {
    tmp = '[...]';
  } else if (!(typeof o.toString === 'function')) {
    tmp = anyToString(o);
  } else {
    // Inline function 'kotlin.js.unsafeCast' call
    tmp = o.toString();
  }
  return tmp;
}
function objectCreate(proto) {
  proto = proto === VOID ? null : proto;
  return Object.create(proto);
}
function defineProp(obj, name, getter, setter, enumerable) {
  return Object.defineProperty(obj, name, {configurable: true, get: getter, set: setter, enumerable: enumerable});
}
function anyToString(o) {
  return Object.prototype.toString.call(o);
}
function equals(obj1, obj2) {
  if (obj1 == null) {
    return obj2 == null;
  }
  if (obj2 == null) {
    return false;
  }
  if (typeof obj1 === 'object' && typeof obj1.equals === 'function') {
    return obj1.equals(obj2);
  }
  if (obj1 !== obj1) {
    return obj2 !== obj2;
  }
  if (typeof obj1 === 'number' && typeof obj2 === 'number') {
    var tmp;
    if (obj1 === obj2) {
      var tmp_0;
      if (obj1 !== 0) {
        tmp_0 = true;
      } else {
        // Inline function 'kotlin.js.asDynamic' call
        var tmp_1 = 1 / obj1;
        // Inline function 'kotlin.js.asDynamic' call
        tmp_0 = tmp_1 === 1 / obj2;
      }
      tmp = tmp_0;
    } else {
      tmp = false;
    }
    return tmp;
  }
  if (isCallableReference(obj1) && isCallableReference(obj2)) {
    if (obj1 === obj2)
      return true;
    if (obj1.$id != obj2.$id)
      return false;
    if (obj1.$flags != obj2.$flags)
      return false;
    if (obj1.$arity != obj2.$arity)
      return false;
    if (obj1.$bound == null && obj2.$bound == null)
      return true;
    if (obj1.$bound === obj2.$bound)
      return true;
    if (!isJsArray(obj1.$bound) || !isJsArray(obj2.$bound))
      return false;
    // Inline function 'kotlin.js.unsafeCast' call
    var bound1 = obj1.$bound;
    // Inline function 'kotlin.js.unsafeCast' call
    var bound2 = obj2.$bound;
    return contentEqualsInternal(bound1, bound2);
  }
  return obj1 === obj2;
}
function hashCode_0(obj) {
  if (obj == null)
    return 0;
  var typeOf = typeof obj;
  var tmp;
  switch (typeOf) {
    case 'object':
      tmp = 'function' === typeof obj.hashCode ? obj.hashCode() : getObjectHashCode(obj);
      break;
    case 'function':
      tmp = isCallableReference(obj) ? getCallableReferenceHashCode(obj) : getObjectHashCode(obj);
      break;
    case 'number':
      tmp = getNumberHashCode(obj);
      break;
    case 'boolean':
      // Inline function 'kotlin.js.unsafeCast' call

      tmp = getBooleanHashCode(obj);
      break;
    case 'string':
      tmp = getStringHashCode(String(obj));
      break;
    case 'bigint':
      // Inline function 'kotlin.js.unsafeCast' call

      tmp = getBigIntHashCode(obj);
      break;
    case 'symbol':
      tmp = getSymbolHashCode(obj);
      break;
    default:
      tmp = function () {
        throw new Error('Unexpected typeof `' + typeOf + '`');
      }();
      break;
  }
  return tmp;
}
function getCallableReferenceHashCode(obj) {
  // Inline function 'kotlin.js.unsafeCast' call
  var hash = obj.$flags;
  hash = imul_0(31, hash) + hashCode_0(obj.$id) | 0;
  var tmp = imul_0(31, hash);
  var tmp0_elvis_lhs = obj.$arity;
  // Inline function 'kotlin.js.unsafeCast' call
  hash = tmp + (tmp0_elvis_lhs == null ? -1 : tmp0_elvis_lhs) | 0;
  var bound = obj.$bound;
  if (bound != null && isJsArray(bound)) {
    // Inline function 'kotlin.js.unsafeCast' call
    var boundArray = bound;
    hash = imul_0(31, hash) + contentHashCodeInternal(boundArray) | 0;
  }
  return hash;
}
function getBooleanHashCode(value) {
  return value ? 1231 : 1237;
}
function getStringHashCode(str) {
  var hash = 0;
  var length = str.length;
  var inductionVariable = 0;
  var last = length - 1 | 0;
  if (inductionVariable <= last)
    do {
      var i = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      // Inline function 'kotlin.js.asDynamic' call
      var code = str.charCodeAt(i);
      hash = imul_0(hash, 31) + code | 0;
    }
     while (!(i === last));
  return hash;
}
function getBigIntHashCode(value) {
  var shiftNumber = BigInt(32);
  var mask = BigInt(4.294967295E9);
  var bigNumber = abs(value);
  var hashCode = 0;
  var tmp;
  // Inline function 'kotlin.js.internal.isNegative' call
  if (value < 0) {
    tmp = -1;
  } else {
    tmp = 1;
  }
  var signum = tmp;
  $l$loop: while (true) {
    // Inline function 'kotlin.js.internal.isZero' call
    if (!!(bigNumber == 0)) {
      break $l$loop;
    }
    // Inline function 'kotlin.js.internal.and' call
    // Inline function 'kotlin.js.jsBitwiseAnd' call
    // Inline function 'kotlin.js.unsafeCast' call
    // Inline function 'kotlin.js.asDynamic' call
    // Inline function 'kotlin.js.internal.toNumber' call
    var self_0 = bigNumber & mask;
    // Inline function 'kotlin.js.unsafeCast' call
    // Inline function 'kotlin.js.unsafeCast' call
    // Inline function 'kotlin.js.asDynamic' call
    var chunk = Number(self_0);
    hashCode = imul_0(31, hashCode) + chunk | 0;
    // Inline function 'kotlin.js.internal.shr' call
    // Inline function 'kotlin.js.unsafeCast' call
    // Inline function 'kotlin.js.asDynamic' call
    bigNumber = bigNumber >> shiftNumber;
  }
  return imul_0(hashCode, signum);
}
function getSymbolHashCode(value) {
  var hashCodeMap = symbolIsSharable(value) ? getSymbolMap() : getSymbolWeakMap();
  var cachedHashCode = hashCodeMap.get(value);
  if (cachedHashCode !== VOID)
    return cachedHashCode;
  var hash = calculateRandomHash();
  hashCodeMap.set(value, hash);
  return hash;
}
function symbolIsSharable(symbol) {
  return Symbol.keyFor(symbol) != VOID;
}
function getSymbolMap() {
  if (symbolMap === VOID) {
    symbolMap = new Map();
  }
  return symbolMap;
}
function getSymbolWeakMap() {
  if (symbolWeakMap === VOID) {
    symbolWeakMap = new WeakMap();
  }
  return symbolWeakMap;
}
var symbolMap;
var symbolWeakMap;
function unboxIntrinsic(x) {
  // Inline function 'kotlin.error' call
  var message = 'Should be lowered';
  throw IllegalStateException_init_$Create$_0(toString_1(message));
}
function captureStack(instance, constructorFunction) {
  if (Error.captureStackTrace != null) {
    Error.captureStackTrace(instance, constructorFunction);
  } else {
    // Inline function 'kotlin.js.asDynamic' call
    instance.stack = (new Error()).stack;
  }
}
function protoOf(constructor) {
  return constructor.prototype;
}
function defineMessage(message, cause) {
  var tmp;
  if (isUndefined(message)) {
    var tmp_0;
    if (isUndefined(cause)) {
      tmp_0 = message;
    } else {
      var tmp1_elvis_lhs = cause == null ? null : cause.toString();
      tmp_0 = tmp1_elvis_lhs == null ? VOID : tmp1_elvis_lhs;
    }
    tmp = tmp_0;
  } else {
    tmp = message == null ? VOID : message;
  }
  return tmp;
}
function isUndefined(value) {
  return value === VOID;
}
function extendThrowable(this_, message, cause) {
  defineFieldOnInstance(this_, 'message', defineMessage(message, cause));
  defineFieldOnInstance(this_, 'cause', cause);
  defineFieldOnInstance(this_, 'name', Object.getPrototypeOf(this_).constructor.name);
}
function defineFieldOnInstance(this_, name, value) {
  Object.defineProperty(this_, name, {configurable: true, writable: true, value: value});
}
function noWhenBranchMatchedException() {
  throw NoWhenBranchMatchedException_init_$Create$();
}
function THROW_NPE() {
  throw NullPointerException_init_$Create$();
}
function THROW_CCE() {
  throw ClassCastException_init_$Create$();
}
function ensureNotNull(v) {
  var tmp;
  if (v == null) {
    THROW_NPE();
  } else {
    tmp = v;
  }
  return tmp;
}
function isLongCompiledToBigInt() {
  return typeof new Long(2, 0) === 'bigint';
}
function jsGenerateInterfaceSymbol() {
  return generateInterfaceSymbolById();
}
function createMetadata(kind, name, defaultConstructor, associatedObjectKey, associatedObjects, suspendArity) {
  var undef = VOID;
  return {kind: kind, simpleName: name, associatedObjectKey: associatedObjectKey, associatedObjects: associatedObjects, suspendArity: suspendArity, $kClass$: undef, defaultConstructor: defaultConstructor};
}
function initMetadataForClass(ctor, name, defaultConstructor, parent, interfaces, suspendArity, associatedObjectKey, associatedObjects) {
  var kind = 'class';
  initMetadataFor(kind, ctor, name, defaultConstructor, parent, interfaces, suspendArity, associatedObjectKey, associatedObjects);
}
function initMetadataFor(kind, ctor, name, defaultConstructor, parent, interfaces, suspendArity, associatedObjectKey, associatedObjects) {
  if (!(parent == null)) {
    ctor.prototype = Object.create(parent.prototype);
    ctor.prototype.constructor = ctor;
  }
  var metadata = createMetadata(kind, name, defaultConstructor, associatedObjectKey, associatedObjects, suspendArity);
  ctor.$metadata$ = metadata;
  var prototype = ctor.prototype;
  if (!(interfaces == null)) {
    var inductionVariable = 0;
    var last = interfaces.length;
    while (inductionVariable < last) {
      var i = interfaces[inductionVariable];
      inductionVariable = inductionVariable + 1 | 0;
      Object.assign(prototype, i.prototype);
      prototype[i.Symbol] = true;
    }
  }
  if (kind === 'interface') {
    ctor.Symbol = generateInterfaceSymbolById();
  }
}
function generateInterfaceSymbolById() {
  return '#__interface_' + generateInterfaceId();
}
function generateInterfaceId() {
  if (globalInterfaceId === VOID) {
    globalInterfaceId = 0;
  }
  // Inline function 'kotlin.js.unsafeCast' call
  globalInterfaceId = globalInterfaceId + 1 | 0;
  return globalInterfaceId;
}
var globalInterfaceId;
function initMetadataForObject(ctor, name, defaultConstructor, parent, interfaces, suspendArity, associatedObjectKey, associatedObjects) {
  var kind = 'object';
  initMetadataFor(kind, ctor, name, defaultConstructor, parent, interfaces, suspendArity, associatedObjectKey, associatedObjects);
}
function initMetadataForInterface(ctor, name, defaultConstructor, parent, interfaces, suspendArity, associatedObjectKey, associatedObjects) {
  var kind = 'interface';
  initMetadataFor(kind, ctor, name, defaultConstructor, parent, interfaces, suspendArity, associatedObjectKey, associatedObjects);
}
function initMetadataForLambda(ctor, parent, interfaces, suspendArity) {
  initMetadataForClass(ctor, 'Lambda', VOID, parent, interfaces, suspendArity, VOID, VOID);
}
function initMetadataForCoroutine(ctor, parent, interfaces, suspendArity) {
  initMetadataForClass(ctor, 'Coroutine', VOID, parent, interfaces, suspendArity, VOID, VOID);
}
function initMetadataForFunctionReference(ctor, parent, interfaces, suspendArity) {
  initMetadataForClass(ctor, 'FunctionReference', VOID, parent, interfaces, suspendArity, VOID, VOID);
}
function initMetadataForCompanion(ctor, parent, interfaces, suspendArity) {
  initMetadataForObject(ctor, 'Companion', VOID, parent, interfaces, suspendArity, VOID, VOID);
}
function numberToInt(a) {
  var tmp;
  if (a instanceof Long) {
    tmp = convertToInt(a);
  } else {
    tmp = doubleToInt(a);
  }
  return tmp;
}
function doubleToInt(a) {
  var tmp;
  if (a > 2147483647) {
    tmp = 2147483647;
  } else if (a < -2147483648) {
    tmp = -2147483648;
  } else {
    // Inline function 'kotlin.js.jsBitwiseOr' call
    tmp = a | 0;
  }
  return tmp;
}
function toShort(a) {
  // Inline function 'kotlin.js.unsafeCast' call
  return a << 16 >> 16;
}
function numberRangeToNumber(start, endInclusive) {
  return new IntRange(start, endInclusive);
}
function isArrayish(o) {
  return isJsArray(o) || isView(o);
}
function isJsArray(obj) {
  // Inline function 'kotlin.js.unsafeCast' call
  return Array.isArray(obj);
}
function isCallableReference(value) {
  return typeof value === 'function' && value.$flags != null && value.$arity != null;
}
function isInterface(obj, iface) {
  return obj[iface.Symbol] === true;
}
function isArray(obj) {
  var tmp;
  if (isJsArray(obj)) {
    // Inline function 'kotlin.js.asDynamic' call
    tmp = !obj.$type$;
  } else {
    tmp = false;
  }
  return tmp;
}
function isNumber(a) {
  var tmp;
  if (typeof a === 'number') {
    tmp = true;
  } else {
    tmp = a instanceof Long;
  }
  return tmp;
}
function isComparable(value) {
  var type = typeof value;
  return type === 'string' || type === 'boolean' || isNumber(value) || isInterface(value, Comparable);
}
function isCharSequence(value) {
  return typeof value === 'string' || isInterface(value, CharSequence);
}
function get_VOID() {
  _init_properties_void_kt__3zg9as();
  return VOID;
}
var VOID;
var properties_initialized_void_kt_e4ret2;
function _init_properties_void_kt__3zg9as() {
  if (!properties_initialized_void_kt_e4ret2) {
    properties_initialized_void_kt_e4ret2 = true;
    VOID = void 0;
  }
}
function copyOf(_this__u8e3s4, newSize) {
  // Inline function 'kotlin.require' call
  if (!(newSize >= 0)) {
    var message = 'Invalid new array size: ' + newSize + '.';
    throw IllegalArgumentException_init_$Create$_0(toString_1(message));
  }
  var size = _this__u8e3s4.length;
  var tmp;
  if (newSize < 16 || size < 16) {
    tmp = fillFrom(_this__u8e3s4, new Int32Array(newSize));
  } else if (newSize > size) {
    // Inline function 'kotlin.also' call
    var this_0 = new Int32Array(newSize);
    // Inline function 'kotlin.js.asDynamic' call
    this_0.set(_this__u8e3s4);
    tmp = this_0;
  } else {
    // Inline function 'kotlin.js.asDynamic' call
    tmp = _this__u8e3s4.slice(0, newSize);
  }
  return tmp;
}
function copyOf_0(_this__u8e3s4, newSize) {
  // Inline function 'kotlin.require' call
  if (!(newSize >= 0)) {
    var message = 'Invalid new array size: ' + newSize + '.';
    throw IllegalArgumentException_init_$Create$_0(toString_1(message));
  }
  if (!false)
    return fillFrom(_this__u8e3s4, longArray(newSize));
  var size = _this__u8e3s4.length;
  var tmp;
  if (newSize < 16 || size < 16) {
    tmp = fillFrom(_this__u8e3s4, longArray(newSize));
  } else if (newSize > size) {
    // Inline function 'kotlin.also' call
    var this_0 = longArray(newSize);
    // Inline function 'kotlin.js.asDynamic' call
    this_0.set(_this__u8e3s4);
    tmp = this_0;
  } else {
    // Inline function 'kotlin.js.asDynamic' call
    tmp = _this__u8e3s4.slice(0, newSize);
  }
  return tmp;
}
function fill(_this__u8e3s4, element, fromIndex, toIndex) {
  fromIndex = fromIndex === VOID ? 0 : fromIndex;
  toIndex = toIndex === VOID ? _this__u8e3s4.length : toIndex;
  Companion_instance_3.r1(fromIndex, toIndex, _this__u8e3s4.length);
  // Inline function 'kotlin.js.nativeFill' call
  // Inline function 'kotlin.js.asDynamic' call
  _this__u8e3s4.fill(element, fromIndex, toIndex);
}
function asList(_this__u8e3s4) {
  // Inline function 'kotlin.js.unsafeCast' call
  // Inline function 'kotlin.js.asDynamic' call
  return new ArrayList(_this__u8e3s4);
}
function sortWith(_this__u8e3s4, comparator) {
  if (_this__u8e3s4.length > 1) {
    sortArrayWith(_this__u8e3s4, comparator);
  }
}
function copyOf_1(_this__u8e3s4, newSize) {
  // Inline function 'kotlin.require' call
  if (!(newSize >= 0)) {
    var message = 'Invalid new array size: ' + newSize + '.';
    throw IllegalArgumentException_init_$Create$_0(toString_1(message));
  }
  return arrayCopyResize(_this__u8e3s4, newSize, null);
}
function isWhitespaceImpl(_this__u8e3s4) {
  // Inline function 'kotlin.code' call
  var ch = Char__toInt_impl_vasixd(_this__u8e3s4);
  return (9 <= ch ? ch <= 13 : false) || (28 <= ch ? ch <= 32 : false) || ch === 160 || (ch > 4096 && (ch === 5760 || (8192 <= ch ? ch <= 8202 : false) || ch === 8232 || ch === 8233 || ch === 8239 || ch === 8287 || ch === 12288));
}
function Comparator() {
}
function isNaN_0(_this__u8e3s4) {
  return !(_this__u8e3s4 === _this__u8e3s4);
}
function isFinite(_this__u8e3s4) {
  return !isInfinite(_this__u8e3s4) && !isNaN_0(_this__u8e3s4);
}
function isInfinite(_this__u8e3s4) {
  return _this__u8e3s4 === Infinity || _this__u8e3s4 === -Infinity;
}
function takeHighestOneBit(_this__u8e3s4) {
  var tmp;
  if (_this__u8e3s4 === 0) {
    tmp = 0;
  } else {
    // Inline function 'kotlin.countLeadingZeroBits' call
    tmp = 1 << (31 - clz32(_this__u8e3s4) | 0);
  }
  return tmp;
}
function Unit() {
}
protoOf(Unit).toString = function () {
  return 'kotlin.Unit';
};
var Unit_instance;
function Unit_getInstance() {
  return Unit_instance;
}
function uintToDouble(value) {
  return (value & 2147483647) + ((value >>> 31 | 0) << 30) * 2;
}
function collectionToArray(collection) {
  return collectionToArrayCommonImpl(collection);
}
function terminateCollectionToArray(collectionSize, array) {
  return array;
}
function arrayOfNulls(reference, size) {
  // Inline function 'kotlin.arrayOfNulls' call
  // Inline function 'kotlin.js.unsafeCast' call
  // Inline function 'kotlin.js.asDynamic' call
  return Array(size);
}
function listOf(element) {
  // Inline function 'kotlin.arrayOf' call
  // Inline function 'kotlin.js.unsafeCast' call
  // Inline function 'kotlin.js.asDynamic' call
  var tmp$ret$0 = [element];
  return new ArrayList(tmp$ret$0);
}
function sort(_this__u8e3s4) {
  collectionsSort(_this__u8e3s4, naturalOrder());
}
function copyToArray(collection) {
  var tmp;
  // Inline function 'kotlin.js.asDynamic' call
  if (collection.toArray !== undefined) {
    // Inline function 'kotlin.js.asDynamic' call
    // Inline function 'kotlin.js.unsafeCast' call
    tmp = collection.toArray();
  } else {
    // Inline function 'kotlin.js.unsafeCast' call
    // Inline function 'kotlin.js.asDynamic' call
    tmp = collectionToArray(collection);
  }
  return tmp;
}
function checkIndexOverflow(index) {
  if (index < 0) {
    throwIndexOverflow();
  }
  return index;
}
function arrayCopy(source, destination, destinationOffset, startIndex, endIndex) {
  Companion_instance_3.r1(startIndex, endIndex, source.length);
  var rangeSize = endIndex - startIndex | 0;
  Companion_instance_3.r1(destinationOffset, destinationOffset + rangeSize | 0, destination.length);
  if (isView(destination) && isView(source)) {
    // Inline function 'kotlin.js.asDynamic' call
    var subrange = source.subarray(startIndex, endIndex);
    // Inline function 'kotlin.js.asDynamic' call
    destination.set(subrange, destinationOffset);
  } else {
    if (!(source === destination) || destinationOffset <= startIndex) {
      var inductionVariable = 0;
      if (inductionVariable < rangeSize)
        do {
          var index = inductionVariable;
          inductionVariable = inductionVariable + 1 | 0;
          destination[destinationOffset + index | 0] = source[startIndex + index | 0];
        }
         while (inductionVariable < rangeSize);
    } else {
      var inductionVariable_0 = rangeSize - 1 | 0;
      if (0 <= inductionVariable_0)
        do {
          var index_0 = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + -1 | 0;
          destination[destinationOffset + index_0 | 0] = source[startIndex + index_0 | 0];
        }
         while (0 <= inductionVariable_0);
    }
  }
}
function collectionsSort(list, comparator) {
  if (list.j() <= 1)
    return Unit_instance;
  var array = copyToArray(list);
  sortArrayWith(array, comparator);
  var inductionVariable = 0;
  var last = array.length;
  if (inductionVariable < last)
    do {
      var i = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      list.s1(i, array[i]);
    }
     while (inductionVariable < last);
}
function sortWith_0(_this__u8e3s4, comparator) {
  collectionsSort(_this__u8e3s4, comparator);
}
function setOf(element) {
  return hashSetOf([element]);
}
function mapCapacity(expectedSize) {
  return expectedSize;
}
function checkCountOverflow(count) {
  if (count < 0) {
    throwCountOverflow();
  }
  return count;
}
function AbstractMutableCollection$removeAll$lambda($elements) {
  return function (it) {
    return $elements.w(it);
  };
}
function AbstractMutableCollection() {
  AbstractCollection.call(this);
}
protoOf(AbstractMutableCollection).t1 = function (elements) {
  this.u1();
  var modified = false;
  var _iterator__ex2g4s = elements.g();
  while (_iterator__ex2g4s.h()) {
    var element = _iterator__ex2g4s.i();
    if (this.e(element))
      modified = true;
  }
  return modified;
};
protoOf(AbstractMutableCollection).x = function (elements) {
  this.u1();
  var tmp = isInterface(this, MutableIterable) ? this : THROW_CCE();
  return removeAll(tmp, AbstractMutableCollection$removeAll$lambda(elements));
};
protoOf(AbstractMutableCollection).toJSON = function () {
  return this.toArray();
};
protoOf(AbstractMutableCollection).u1 = function () {
};
function IteratorImpl($outer) {
  this.x1_1 = $outer;
  this.v1_1 = 0;
  this.w1_1 = -1;
}
protoOf(IteratorImpl).h = function () {
  return this.v1_1 < this.x1_1.j();
};
protoOf(IteratorImpl).i = function () {
  if (!this.h())
    throw NoSuchElementException_init_$Create$();
  var tmp = this;
  var _unary__edvuaz = this.v1_1;
  this.v1_1 = _unary__edvuaz + 1 | 0;
  tmp.w1_1 = _unary__edvuaz;
  return this.x1_1.o(this.w1_1);
};
protoOf(IteratorImpl).y1 = function () {
  // Inline function 'kotlin.check' call
  if (!!(this.w1_1 === -1)) {
    var message = 'Call next() or previous() before removing element from the iterator.';
    throw IllegalStateException_init_$Create$_0(toString_1(message));
  }
  this.x1_1.a2(this.w1_1);
  this.v1_1 = this.w1_1;
  this.w1_1 = -1;
};
function ListIteratorImpl($outer, index) {
  this.e2_1 = $outer;
  IteratorImpl.call(this, $outer);
  Companion_instance_3.f2(index, this.e2_1.j());
  this.v1_1 = index;
}
protoOf(ListIteratorImpl).g2 = function () {
  return this.v1_1 > 0;
};
protoOf(ListIteratorImpl).h2 = function () {
  if (!this.g2())
    throw NoSuchElementException_init_$Create$();
  var tmp = this;
  this.v1_1 = this.v1_1 - 1 | 0;
  tmp.w1_1 = this.v1_1;
  return this.e2_1.o(this.w1_1);
};
function AbstractMutableList() {
  AbstractMutableCollection.call(this);
  this.z1_1 = 0;
}
protoOf(AbstractMutableList).e = function (element) {
  this.u1();
  this.i2(this.j(), element);
  return true;
};
protoOf(AbstractMutableList).g = function () {
  return new IteratorImpl(this);
};
protoOf(AbstractMutableList).w = function (element) {
  return this.y(element) >= 0;
};
protoOf(AbstractMutableList).y = function (element) {
  var tmp$ret$0;
  $l$block: {
    // Inline function 'kotlin.collections.indexOfFirst' call
    var index = 0;
    var _iterator__ex2g4s = this.g();
    while (_iterator__ex2g4s.h()) {
      var item = _iterator__ex2g4s.i();
      if (equals(item, element)) {
        tmp$ret$0 = index;
        break $l$block;
      }
      index = index + 1 | 0;
    }
    tmp$ret$0 = -1;
  }
  return tmp$ret$0;
};
protoOf(AbstractMutableList).k = function (index) {
  return new ListIteratorImpl(this, index);
};
protoOf(AbstractMutableList).equals = function (other) {
  if (other === this)
    return true;
  if (!(!(other == null) ? isInterface(other, KtList) : false))
    return false;
  return Companion_instance_3.j2(this, other);
};
protoOf(AbstractMutableList).hashCode = function () {
  return Companion_instance_3.k2(this);
};
function AbstractMutableMap() {
  AbstractMap.call(this);
  this.n2_1 = null;
  this.o2_1 = null;
}
function AbstractMutableSet() {
  AbstractMutableCollection.call(this);
}
protoOf(AbstractMutableSet).equals = function (other) {
  if (other === this)
    return true;
  if (!(!(other == null) ? isInterface(other, KtSet) : false))
    return false;
  return Companion_instance_5.t2(this, other);
};
protoOf(AbstractMutableSet).hashCode = function () {
  return Companion_instance_5.u2(this);
};
function arrayOfUninitializedElements(capacity) {
  // Inline function 'kotlin.require' call
  if (!(capacity >= 0)) {
    var message = 'capacity must be non-negative.';
    throw IllegalArgumentException_init_$Create$_0(toString_1(message));
  }
  // Inline function 'kotlin.arrayOfNulls' call
  // Inline function 'kotlin.js.unsafeCast' call
  // Inline function 'kotlin.js.asDynamic' call
  return Array(capacity);
}
function resetRange(_this__u8e3s4, fromIndex, toIndex) {
  // Inline function 'kotlin.js.nativeFill' call
  // Inline function 'kotlin.js.asDynamic' call
  _this__u8e3s4.fill(null, fromIndex, toIndex);
}
function copyOfUninitializedElements(_this__u8e3s4, newSize) {
  // Inline function 'kotlin.js.unsafeCast' call
  // Inline function 'kotlin.js.asDynamic' call
  return copyOf_1(_this__u8e3s4, newSize);
}
function resetAt(_this__u8e3s4, index) {
  // Inline function 'kotlin.js.unsafeCast' call
  // Inline function 'kotlin.js.asDynamic' call
  _this__u8e3s4[index] = null;
}
function Companion_1() {
  Companion_instance_1 = this;
  var tmp = this;
  // Inline function 'kotlin.also' call
  var this_0 = ArrayList_init_$Create$_0(0);
  this_0.n_1 = true;
  tmp.v2_1 = this_0;
}
var Companion_instance_1;
function Companion_getInstance_1() {
  if (Companion_instance_1 == null)
    new Companion_1();
  return Companion_instance_1;
}
function ArrayList_init_$Init$($this) {
  // Inline function 'kotlin.emptyArray' call
  var tmp$ret$0 = [];
  ArrayList.call($this, tmp$ret$0);
  return $this;
}
function ArrayList_init_$Create$() {
  return ArrayList_init_$Init$(objectCreate(protoOf(ArrayList)));
}
function ArrayList_init_$Init$_0(initialCapacity, $this) {
  // Inline function 'kotlin.emptyArray' call
  var tmp$ret$0 = [];
  ArrayList.call($this, tmp$ret$0);
  // Inline function 'kotlin.require' call
  if (!(initialCapacity >= 0)) {
    var message = 'Negative initial capacity: ' + initialCapacity;
    throw IllegalArgumentException_init_$Create$_0(toString_1(message));
  }
  return $this;
}
function ArrayList_init_$Create$_0(initialCapacity) {
  return ArrayList_init_$Init$_0(initialCapacity, objectCreate(protoOf(ArrayList)));
}
function ArrayList_init_$Init$_1(elements, $this) {
  // Inline function 'kotlin.collections.toTypedArray' call
  var tmp$ret$0 = copyToArray(elements);
  ArrayList.call($this, tmp$ret$0);
  return $this;
}
function ArrayList_init_$Create$_1(elements) {
  return ArrayList_init_$Init$_1(elements, objectCreate(protoOf(ArrayList)));
}
function increaseLength($this, amount) {
  var previous = $this.j();
  // Inline function 'kotlin.js.asDynamic' call
  $this.m_1.length = $this.j() + amount | 0;
  return previous;
}
function rangeCheck($this, index) {
  // Inline function 'kotlin.apply' call
  Companion_instance_3.w2(index, $this.j());
  return index;
}
function insertionRangeCheck($this, index) {
  // Inline function 'kotlin.apply' call
  Companion_instance_3.f2(index, $this.j());
  return index;
}
function ArrayList(array) {
  Companion_getInstance_1();
  AbstractMutableList.call(this);
  this.m_1 = array;
  this.n_1 = false;
}
protoOf(ArrayList).j = function () {
  return this.m_1.length;
};
protoOf(ArrayList).o = function (index) {
  return this.m_1[rangeCheck(this, index)];
};
protoOf(ArrayList).s1 = function (index, element) {
  this.u1();
  rangeCheck(this, index);
  // Inline function 'kotlin.apply' call
  var this_0 = this.m_1[index];
  this.m_1[index] = element;
  return this_0;
};
protoOf(ArrayList).e = function (element) {
  this.u1();
  // Inline function 'kotlin.js.asDynamic' call
  this.m_1.push(element);
  this.z1_1 = this.z1_1 + 1 | 0;
  return true;
};
protoOf(ArrayList).i2 = function (index, element) {
  this.u1();
  // Inline function 'kotlin.js.asDynamic' call
  this.m_1.splice(insertionRangeCheck(this, index), 0, element);
  this.z1_1 = this.z1_1 + 1 | 0;
};
protoOf(ArrayList).t1 = function (elements) {
  this.u1();
  if (elements.p())
    return false;
  var offset = increaseLength(this, elements.j());
  // Inline function 'kotlin.collections.forEachIndexed' call
  var index = 0;
  var _iterator__ex2g4s = elements.g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    var index_0 = checkIndexOverflow(_unary__edvuaz);
    this.m_1[offset + index_0 | 0] = item;
  }
  this.z1_1 = this.z1_1 + 1 | 0;
  return true;
};
protoOf(ArrayList).a2 = function (index) {
  this.u1();
  rangeCheck(this, index);
  this.z1_1 = this.z1_1 + 1 | 0;
  var tmp;
  if (index === get_lastIndex_1(this)) {
    // Inline function 'kotlin.js.asDynamic' call
    tmp = this.m_1.pop();
  } else {
    // Inline function 'kotlin.js.asDynamic' call
    tmp = this.m_1.splice(index, 1)[0];
  }
  return tmp;
};
protoOf(ArrayList).y = function (element) {
  return indexOf(this.m_1, element);
};
protoOf(ArrayList).toString = function () {
  return arrayToString(this.m_1);
};
protoOf(ArrayList).x2 = function () {
  return [].slice.call(this.m_1);
};
protoOf(ArrayList).toArray = function () {
  return this.x2();
};
protoOf(ArrayList).u1 = function () {
  if (this.n_1)
    throw UnsupportedOperationException_init_$Create$();
};
var _stableSortingIsSupported;
function sortArrayWith(array, comparator) {
  if (getStableSortingIsSupported()) {
    var comparison = sortArrayWith$lambda(comparator);
    // Inline function 'kotlin.js.asDynamic' call
    array.sort(comparison);
  } else {
    // Inline function 'kotlin.js.unsafeCast' call
    // Inline function 'kotlin.js.asDynamic' call
    mergeSort(array, 0, get_lastIndex_0(array), comparator);
  }
}
function getStableSortingIsSupported() {
  var tmp0_safe_receiver = _stableSortingIsSupported;
  if (tmp0_safe_receiver == null)
    null;
  else {
    // Inline function 'kotlin.let' call
    return tmp0_safe_receiver;
  }
  _stableSortingIsSupported = false;
  // Inline function 'kotlin.js.unsafeCast' call
  var array = [];
  var inductionVariable = 0;
  if (inductionVariable < 600)
    do {
      var index = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      // Inline function 'kotlin.js.asDynamic' call
      array.push(index);
    }
     while (inductionVariable < 600);
  var comparison = getStableSortingIsSupported$lambda;
  // Inline function 'kotlin.js.asDynamic' call
  array.sort(comparison);
  var inductionVariable_0 = 1;
  var last = array.length;
  if (inductionVariable_0 < last)
    do {
      var index_0 = inductionVariable_0;
      inductionVariable_0 = inductionVariable_0 + 1 | 0;
      var a = array[index_0 - 1 | 0];
      var b = array[index_0];
      if ((a & 3) === (b & 3) && a >= b)
        return false;
    }
     while (inductionVariable_0 < last);
  _stableSortingIsSupported = true;
  return true;
}
function mergeSort(array, start, endInclusive, comparator) {
  // Inline function 'kotlin.arrayOfNulls' call
  var size = array.length;
  // Inline function 'kotlin.js.unsafeCast' call
  // Inline function 'kotlin.js.asDynamic' call
  var buffer = Array(size);
  var result = mergeSort_0(array, buffer, start, endInclusive, comparator);
  if (!(result === array)) {
    var inductionVariable = start;
    if (inductionVariable <= endInclusive)
      do {
        var i = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        array[i] = result[i];
      }
       while (!(i === endInclusive));
  }
}
function mergeSort_0(array, buffer, start, end, comparator) {
  if (start === end) {
    return array;
  }
  var median = (start + end | 0) / 2 | 0;
  var left = mergeSort_0(array, buffer, start, median, comparator);
  var right = mergeSort_0(array, buffer, median + 1 | 0, end, comparator);
  var target = left === buffer ? array : buffer;
  var leftIndex = start;
  var rightIndex = median + 1 | 0;
  var inductionVariable = start;
  if (inductionVariable <= end)
    do {
      var i = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      if (leftIndex <= median && rightIndex <= end) {
        var leftValue = left[leftIndex];
        var rightValue = right[rightIndex];
        if (comparator.compare(leftValue, rightValue) <= 0) {
          target[i] = leftValue;
          leftIndex = leftIndex + 1 | 0;
        } else {
          target[i] = rightValue;
          rightIndex = rightIndex + 1 | 0;
        }
      } else if (leftIndex <= median) {
        target[i] = left[leftIndex];
        leftIndex = leftIndex + 1 | 0;
      } else {
        target[i] = right[rightIndex];
        rightIndex = rightIndex + 1 | 0;
      }
    }
     while (!(i === end));
  return target;
}
function sortArrayWith$lambda($comparator) {
  return function (a, b) {
    return $comparator.compare(a, b);
  };
}
function getStableSortingIsSupported$lambda(a, b) {
  return (a & 3) - (b & 3) | 0;
}
function HashMap_init_$Init$(internalMap, $this) {
  AbstractMutableMap.call($this);
  HashMap.call($this);
  $this.c3_1 = internalMap;
  return $this;
}
function HashMap_init_$Init$_0($this) {
  HashMap_init_$Init$(InternalHashMap_init_$Create$(), $this);
  return $this;
}
function HashMap_init_$Create$() {
  return HashMap_init_$Init$_0(objectCreate(protoOf(HashMap)));
}
function HashMap_init_$Init$_1(initialCapacity, loadFactor, $this) {
  HashMap_init_$Init$(InternalHashMap_init_$Create$_1(initialCapacity, loadFactor), $this);
  return $this;
}
function HashMap_init_$Init$_2(initialCapacity, $this) {
  HashMap_init_$Init$_1(initialCapacity, 1.0, $this);
  return $this;
}
protoOf(HashMap).c1 = function (key) {
  return this.c3_1.e3(key);
};
protoOf(HashMap).e1 = function () {
  var tmp0_elvis_lhs = this.d3_1;
  var tmp;
  if (tmp0_elvis_lhs == null) {
    // Inline function 'kotlin.also' call
    var this_0 = new HashMapEntrySet(this.c3_1);
    this.d3_1 = this_0;
    tmp = this_0;
  } else {
    tmp = tmp0_elvis_lhs;
  }
  return tmp;
};
protoOf(HashMap).d1 = function (key) {
  return this.c3_1.d1(key);
};
protoOf(HashMap).p2 = function (key, value) {
  return this.c3_1.p2(key, value);
};
protoOf(HashMap).j = function () {
  return this.c3_1.j();
};
function HashMap() {
  this.d3_1 = null;
}
function HashMapEntrySet(backing) {
  HashMapEntrySetBase.call(this, backing);
}
protoOf(HashMapEntrySet).g = function () {
  return this.g3_1.h3();
};
function HashMapEntrySetBase(backing) {
  AbstractMutableSet.call(this);
  this.g3_1 = backing;
}
protoOf(HashMapEntrySetBase).j = function () {
  return this.g3_1.j();
};
protoOf(HashMapEntrySetBase).p = function () {
  return this.g3_1.j() === 0;
};
protoOf(HashMapEntrySetBase).i3 = function (element) {
  return this.g3_1.k3(element);
};
protoOf(HashMapEntrySetBase).w = function (element) {
  if (!(!(element == null) ? isInterface(element, Entry) : false))
    return false;
  return this.i3((!(element == null) ? isInterface(element, Entry) : false) ? element : THROW_CCE());
};
protoOf(HashMapEntrySetBase).j3 = function (element) {
  throw UnsupportedOperationException_init_$Create$();
};
protoOf(HashMapEntrySetBase).e = function (element) {
  return this.j3((!(element == null) ? isInterface(element, Entry) : false) ? element : THROW_CCE());
};
protoOf(HashMapEntrySetBase).t1 = function (elements) {
  throw UnsupportedOperationException_init_$Create$();
};
protoOf(HashMapEntrySetBase).z = function (elements) {
  return this.g3_1.l3(elements);
};
protoOf(HashMapEntrySetBase).u1 = function () {
  return this.g3_1.m3();
};
function HashSet_init_$Init$(map, $this) {
  AbstractMutableSet.call($this);
  HashSet.call($this);
  $this.n3_1 = map;
  return $this;
}
function HashSet_init_$Init$_0($this) {
  HashSet_init_$Init$(InternalHashMap_init_$Create$(), $this);
  return $this;
}
function HashSet_init_$Create$() {
  return HashSet_init_$Init$_0(objectCreate(protoOf(HashSet)));
}
function HashSet_init_$Init$_1(elements, $this) {
  HashSet_init_$Init$(InternalHashMap_init_$Create$_0(elements.j()), $this);
  var _iterator__ex2g4s = elements.g();
  while (_iterator__ex2g4s.h()) {
    var element = _iterator__ex2g4s.i();
    $this.n3_1.p2(element, true);
  }
  return $this;
}
function HashSet_init_$Init$_2(initialCapacity, loadFactor, $this) {
  HashSet_init_$Init$(InternalHashMap_init_$Create$_1(initialCapacity, loadFactor), $this);
  return $this;
}
function HashSet_init_$Init$_3(initialCapacity, $this) {
  HashSet_init_$Init$_2(initialCapacity, 1.0, $this);
  return $this;
}
function HashSet_init_$Create$_0(initialCapacity) {
  return HashSet_init_$Init$_3(initialCapacity, objectCreate(protoOf(HashSet)));
}
protoOf(HashSet).e = function (element) {
  return this.n3_1.p2(element, true) == null;
};
protoOf(HashSet).w = function (element) {
  return this.n3_1.e3(element);
};
protoOf(HashSet).p = function () {
  return this.n3_1.j() === 0;
};
protoOf(HashSet).g = function () {
  return this.n3_1.o3();
};
protoOf(HashSet).j = function () {
  return this.n3_1.j();
};
function HashSet() {
}
function computeHashSize($this, capacity) {
  return takeHighestOneBit(imul_0(coerceAtLeast(capacity, 1), 3));
}
function computeShift($this, hashSize) {
  // Inline function 'kotlin.countLeadingZeroBits' call
  return clz32(hashSize) + 1 | 0;
}
function checkForComodification($this) {
  if (!($this.z3_1.w3_1 === $this.b4_1))
    throw ConcurrentModificationException_init_$Create$_0('The backing map has been modified after this entry was obtained.');
}
function InternalHashMap_init_$Init$($this) {
  InternalHashMap_init_$Init$_0(8, $this);
  return $this;
}
function InternalHashMap_init_$Create$() {
  return InternalHashMap_init_$Init$(objectCreate(protoOf(InternalHashMap)));
}
function InternalHashMap_init_$Init$_0(initialCapacity, $this) {
  InternalHashMap.call($this, arrayOfUninitializedElements(initialCapacity), null, new Int32Array(initialCapacity), new Int32Array(computeHashSize(Companion_instance_2, initialCapacity)), 2, 0);
  return $this;
}
function InternalHashMap_init_$Create$_0(initialCapacity) {
  return InternalHashMap_init_$Init$_0(initialCapacity, objectCreate(protoOf(InternalHashMap)));
}
function InternalHashMap_init_$Init$_1(initialCapacity, loadFactor, $this) {
  InternalHashMap_init_$Init$_0(initialCapacity, $this);
  // Inline function 'kotlin.require' call
  if (!(loadFactor > 0)) {
    var message = 'Non-positive load factor: ' + loadFactor;
    throw IllegalArgumentException_init_$Create$_0(toString_1(message));
  }
  return $this;
}
function InternalHashMap_init_$Create$_1(initialCapacity, loadFactor) {
  return InternalHashMap_init_$Init$_1(initialCapacity, loadFactor, objectCreate(protoOf(InternalHashMap)));
}
function _get_capacity__a9k9f3($this) {
  return $this.p3_1.length;
}
function _get_hashSize__tftcho($this) {
  return $this.s3_1.length;
}
function registerModification($this) {
  $this.w3_1 = $this.w3_1 + 1 | 0;
}
function ensureExtraCapacity($this, n) {
  if (shouldCompact($this, n)) {
    compact($this, true);
  } else {
    ensureCapacity($this, $this.u3_1 + n | 0);
  }
}
function shouldCompact($this, extraCapacity) {
  var spareCapacity = _get_capacity__a9k9f3($this) - $this.u3_1 | 0;
  var gaps = $this.u3_1 - $this.j() | 0;
  return spareCapacity < extraCapacity && (gaps + spareCapacity | 0) >= extraCapacity && gaps >= (_get_capacity__a9k9f3($this) / 4 | 0);
}
function ensureCapacity($this, minCapacity) {
  if (minCapacity < 0)
    throw RuntimeException_init_$Create$_0('too many elements');
  if (minCapacity > _get_capacity__a9k9f3($this)) {
    var newSize = Companion_instance_3.c4(_get_capacity__a9k9f3($this), minCapacity);
    $this.p3_1 = copyOfUninitializedElements($this.p3_1, newSize);
    var tmp = $this;
    var tmp0_safe_receiver = $this.q3_1;
    tmp.q3_1 = tmp0_safe_receiver == null ? null : copyOfUninitializedElements(tmp0_safe_receiver, newSize);
    $this.r3_1 = copyOf($this.r3_1, newSize);
    var newHashSize = computeHashSize(Companion_instance_2, newSize);
    if (newHashSize > _get_hashSize__tftcho($this)) {
      rehash($this, newHashSize);
    }
  }
}
function allocateValuesArray($this) {
  var curValuesArray = $this.q3_1;
  if (!(curValuesArray == null))
    return curValuesArray;
  var newValuesArray = arrayOfUninitializedElements(_get_capacity__a9k9f3($this));
  $this.q3_1 = newValuesArray;
  return newValuesArray;
}
function hash($this, key) {
  return key == null ? 0 : imul_0(hashCode_0(key), -1640531527) >>> $this.v3_1 | 0;
}
function compact($this, updateHashArray) {
  var i = 0;
  var j = 0;
  var valuesArray = $this.q3_1;
  while (i < $this.u3_1) {
    var hash = $this.r3_1[i];
    if (hash >= 0) {
      $this.p3_1[j] = $this.p3_1[i];
      if (!(valuesArray == null)) {
        valuesArray[j] = valuesArray[i];
      }
      if (updateHashArray) {
        $this.r3_1[j] = hash;
        $this.s3_1[hash] = j + 1 | 0;
      }
      j = j + 1 | 0;
    }
    i = i + 1 | 0;
  }
  resetRange($this.p3_1, j, $this.u3_1);
  if (valuesArray == null)
    null;
  else {
    resetRange(valuesArray, j, $this.u3_1);
  }
  $this.u3_1 = j;
}
function rehash($this, newHashSize) {
  registerModification($this);
  if ($this.u3_1 > $this.x3_1) {
    compact($this, false);
  }
  $this.s3_1 = new Int32Array(newHashSize);
  $this.v3_1 = computeShift(Companion_instance_2, newHashSize);
  var i = 0;
  while (i < $this.u3_1) {
    var _unary__edvuaz = i;
    i = _unary__edvuaz + 1 | 0;
    if (!putRehash($this, _unary__edvuaz)) {
      throw IllegalStateException_init_$Create$_0('This cannot happen with fixed magic multiplier and grow-only hash array. Have object hashCodes changed?');
    }
  }
}
function putRehash($this, i) {
  var hash_0 = hash($this, $this.p3_1[i]);
  var probesLeft = $this.t3_1;
  while (true) {
    var index = $this.s3_1[hash_0];
    if (index === 0) {
      $this.s3_1[hash_0] = i + 1 | 0;
      $this.r3_1[i] = hash_0;
      return true;
    }
    probesLeft = probesLeft - 1 | 0;
    if (probesLeft < 0)
      return false;
    var _unary__edvuaz = hash_0;
    hash_0 = _unary__edvuaz - 1 | 0;
    if (_unary__edvuaz === 0)
      hash_0 = _get_hashSize__tftcho($this) - 1 | 0;
  }
}
function findKey($this, key) {
  var hash_0 = hash($this, key);
  var probesLeft = $this.t3_1;
  while (true) {
    var index = $this.s3_1[hash_0];
    if (index === 0)
      return -1;
    if (equals($this.p3_1[index - 1 | 0], key))
      return index - 1 | 0;
    probesLeft = probesLeft - 1 | 0;
    if (probesLeft < 0)
      return -1;
    var _unary__edvuaz = hash_0;
    hash_0 = _unary__edvuaz - 1 | 0;
    if (_unary__edvuaz === 0)
      hash_0 = _get_hashSize__tftcho($this) - 1 | 0;
  }
}
function addKey($this, key) {
  $this.m3();
  retry: while (true) {
    var hash_0 = hash($this, key);
    var tentativeMaxProbeDistance = coerceAtMost(imul_0($this.t3_1, 2), _get_hashSize__tftcho($this) / 2 | 0);
    var probeDistance = 0;
    while (true) {
      var index = $this.s3_1[hash_0];
      if (index === 0) {
        if ($this.u3_1 >= _get_capacity__a9k9f3($this)) {
          ensureExtraCapacity($this, 1);
          continue retry;
        }
        var _unary__edvuaz = $this.u3_1;
        $this.u3_1 = _unary__edvuaz + 1 | 0;
        var putIndex = _unary__edvuaz;
        $this.p3_1[putIndex] = key;
        $this.r3_1[putIndex] = hash_0;
        $this.s3_1[hash_0] = putIndex + 1 | 0;
        $this.x3_1 = $this.x3_1 + 1 | 0;
        registerModification($this);
        if (probeDistance > $this.t3_1)
          $this.t3_1 = probeDistance;
        return putIndex;
      }
      if (equals($this.p3_1[index - 1 | 0], key)) {
        return -index | 0;
      }
      probeDistance = probeDistance + 1 | 0;
      if (probeDistance > tentativeMaxProbeDistance) {
        rehash($this, imul_0(_get_hashSize__tftcho($this), 2));
        continue retry;
      }
      var _unary__edvuaz_0 = hash_0;
      hash_0 = _unary__edvuaz_0 - 1 | 0;
      if (_unary__edvuaz_0 === 0)
        hash_0 = _get_hashSize__tftcho($this) - 1 | 0;
    }
  }
}
function removeEntryAt($this, index) {
  resetAt($this.p3_1, index);
  var tmp0_safe_receiver = $this.q3_1;
  if (tmp0_safe_receiver == null)
    null;
  else {
    resetAt(tmp0_safe_receiver, index);
  }
  removeHashAt($this, $this.r3_1[index]);
  $this.r3_1[index] = -1;
  $this.x3_1 = $this.x3_1 - 1 | 0;
  registerModification($this);
}
function removeHashAt($this, removedHash) {
  var hash_0 = removedHash;
  var hole = removedHash;
  var probeDistance = 0;
  while (true) {
    var _unary__edvuaz = hash_0;
    hash_0 = _unary__edvuaz - 1 | 0;
    if (_unary__edvuaz === 0)
      hash_0 = _get_hashSize__tftcho($this) - 1 | 0;
    var index = $this.s3_1[hash_0];
    probeDistance = probeDistance + 1 | 0;
    if (probeDistance > $this.t3_1) {
      $this.s3_1[hole] = 0;
      return Unit_instance;
    }
    if (index === 0) {
      $this.s3_1[hole] = 0;
      return Unit_instance;
    }
    var otherHash = hash($this, $this.p3_1[index - 1 | 0]);
    if (((otherHash - hash_0 | 0) & (_get_hashSize__tftcho($this) - 1 | 0)) >= probeDistance) {
      $this.s3_1[hole] = index;
      $this.r3_1[index - 1 | 0] = hole;
      hole = hash_0;
      probeDistance = 0;
    }
  }
}
function contentEquals($this, other) {
  return $this.x3_1 === other.j() && $this.l3(other.e1());
}
function Companion_2() {
  this.d4_1 = -1640531527;
  this.e4_1 = 8;
  this.f4_1 = 2;
  this.g4_1 = -1;
}
var Companion_instance_2;
function Companion_getInstance_2() {
  return Companion_instance_2;
}
function Itr(map) {
  this.h4_1 = map;
  this.i4_1 = 0;
  this.j4_1 = -1;
  this.k4_1 = this.h4_1.w3_1;
  this.l4();
}
protoOf(Itr).l4 = function () {
  while (this.i4_1 < this.h4_1.u3_1 && this.h4_1.r3_1[this.i4_1] < 0) {
    this.i4_1 = this.i4_1 + 1 | 0;
  }
};
protoOf(Itr).h = function () {
  return this.i4_1 < this.h4_1.u3_1;
};
protoOf(Itr).y1 = function () {
  this.m4();
  // Inline function 'kotlin.check' call
  if (!!(this.j4_1 === -1)) {
    var message = 'Call next() before removing element from the iterator.';
    throw IllegalStateException_init_$Create$_0(toString_1(message));
  }
  this.h4_1.m3();
  removeEntryAt(this.h4_1, this.j4_1);
  this.j4_1 = -1;
  this.k4_1 = this.h4_1.w3_1;
};
protoOf(Itr).m4 = function () {
  if (!(this.h4_1.w3_1 === this.k4_1))
    throw ConcurrentModificationException_init_$Create$();
};
function KeysItr(map) {
  Itr.call(this, map);
}
protoOf(KeysItr).i = function () {
  this.m4();
  if (this.i4_1 >= this.h4_1.u3_1)
    throw NoSuchElementException_init_$Create$();
  var tmp = this;
  var _unary__edvuaz = this.i4_1;
  this.i4_1 = _unary__edvuaz + 1 | 0;
  tmp.j4_1 = _unary__edvuaz;
  var result = this.h4_1.p3_1[this.j4_1];
  this.l4();
  return result;
};
function EntriesItr(map) {
  Itr.call(this, map);
}
protoOf(EntriesItr).i = function () {
  this.m4();
  if (this.i4_1 >= this.h4_1.u3_1)
    throw NoSuchElementException_init_$Create$();
  var tmp = this;
  var _unary__edvuaz = this.i4_1;
  this.i4_1 = _unary__edvuaz + 1 | 0;
  tmp.j4_1 = _unary__edvuaz;
  var result = new EntryRef(this.h4_1, this.j4_1);
  this.l4();
  return result;
};
protoOf(EntriesItr).v4 = function () {
  if (this.i4_1 >= this.h4_1.u3_1)
    throw NoSuchElementException_init_$Create$();
  var tmp = this;
  var _unary__edvuaz = this.i4_1;
  this.i4_1 = _unary__edvuaz + 1 | 0;
  tmp.j4_1 = _unary__edvuaz;
  // Inline function 'kotlin.hashCode' call
  var tmp0_safe_receiver = this.h4_1.p3_1[this.j4_1];
  var tmp1_elvis_lhs = tmp0_safe_receiver == null ? null : hashCode_0(tmp0_safe_receiver);
  var tmp_0 = tmp1_elvis_lhs == null ? 0 : tmp1_elvis_lhs;
  // Inline function 'kotlin.hashCode' call
  var tmp0_safe_receiver_0 = ensureNotNull(this.h4_1.q3_1)[this.j4_1];
  var tmp1_elvis_lhs_0 = tmp0_safe_receiver_0 == null ? null : hashCode_0(tmp0_safe_receiver_0);
  var result = tmp_0 ^ (tmp1_elvis_lhs_0 == null ? 0 : tmp1_elvis_lhs_0);
  this.l4();
  return result;
};
protoOf(EntriesItr).w4 = function (sb) {
  if (this.i4_1 >= this.h4_1.u3_1)
    throw NoSuchElementException_init_$Create$();
  var tmp = this;
  var _unary__edvuaz = this.i4_1;
  this.i4_1 = _unary__edvuaz + 1 | 0;
  tmp.j4_1 = _unary__edvuaz;
  var key = this.h4_1.p3_1[this.j4_1];
  if (equals(key, this.h4_1))
    sb.z4('(this Map)');
  else
    sb.y4(key);
  sb.a5(_Char___init__impl__6a9atx(61));
  var value = ensureNotNull(this.h4_1.q3_1)[this.j4_1];
  if (equals(value, this.h4_1))
    sb.z4('(this Map)');
  else
    sb.y4(value);
  this.l4();
};
function EntryRef(map, index) {
  this.z3_1 = map;
  this.a4_1 = index;
  this.b4_1 = this.z3_1.w3_1;
}
protoOf(EntryRef).a1 = function () {
  checkForComodification(this);
  return this.z3_1.p3_1[this.a4_1];
};
protoOf(EntryRef).b1 = function () {
  checkForComodification(this);
  return ensureNotNull(this.z3_1.q3_1)[this.a4_1];
};
protoOf(EntryRef).equals = function (other) {
  var tmp;
  var tmp_0;
  if (!(other == null) ? isInterface(other, Entry) : false) {
    tmp_0 = equals(other.a1(), this.a1());
  } else {
    tmp_0 = false;
  }
  if (tmp_0) {
    tmp = equals(other.b1(), this.b1());
  } else {
    tmp = false;
  }
  return tmp;
};
protoOf(EntryRef).hashCode = function () {
  // Inline function 'kotlin.hashCode' call
  var tmp0_safe_receiver = this.a1();
  var tmp1_elvis_lhs = tmp0_safe_receiver == null ? null : hashCode_0(tmp0_safe_receiver);
  var tmp = tmp1_elvis_lhs == null ? 0 : tmp1_elvis_lhs;
  // Inline function 'kotlin.hashCode' call
  var tmp0_safe_receiver_0 = this.b1();
  var tmp1_elvis_lhs_0 = tmp0_safe_receiver_0 == null ? null : hashCode_0(tmp0_safe_receiver_0);
  return tmp ^ (tmp1_elvis_lhs_0 == null ? 0 : tmp1_elvis_lhs_0);
};
protoOf(EntryRef).toString = function () {
  return toString_0(this.a1()) + '=' + toString_0(this.b1());
};
function InternalHashMap(keysArray, valuesArray, presenceArray, hashArray, maxProbeDistance, length) {
  this.p3_1 = keysArray;
  this.q3_1 = valuesArray;
  this.r3_1 = presenceArray;
  this.s3_1 = hashArray;
  this.t3_1 = maxProbeDistance;
  this.u3_1 = length;
  this.v3_1 = computeShift(Companion_instance_2, _get_hashSize__tftcho(this));
  this.w3_1 = 0;
  this.x3_1 = 0;
  this.y3_1 = false;
}
protoOf(InternalHashMap).j = function () {
  return this.x3_1;
};
protoOf(InternalHashMap).d1 = function (key) {
  var index = findKey(this, key);
  if (index < 0)
    return null;
  return ensureNotNull(this.q3_1)[index];
};
protoOf(InternalHashMap).e3 = function (key) {
  return findKey(this, key) >= 0;
};
protoOf(InternalHashMap).p2 = function (key, value) {
  var index = addKey(this, key);
  var valuesArray = allocateValuesArray(this);
  if (index < 0) {
    var oldValue = valuesArray[(-index | 0) - 1 | 0];
    valuesArray[(-index | 0) - 1 | 0] = value;
    return oldValue;
  } else {
    valuesArray[index] = value;
    return null;
  }
};
protoOf(InternalHashMap).equals = function (other) {
  var tmp;
  if (other === this) {
    tmp = true;
  } else {
    var tmp_0;
    if (!(other == null) ? isInterface(other, KtMap) : false) {
      tmp_0 = contentEquals(this, other);
    } else {
      tmp_0 = false;
    }
    tmp = tmp_0;
  }
  return tmp;
};
protoOf(InternalHashMap).hashCode = function () {
  var result = 0;
  var it = this.h3();
  while (it.h()) {
    result = result + it.v4() | 0;
  }
  return result;
};
protoOf(InternalHashMap).toString = function () {
  var sb = StringBuilder_init_$Create$(2 + imul_0(this.x3_1, 3) | 0);
  sb.z4('{');
  var i = 0;
  var it = this.h3();
  while (it.h()) {
    if (i > 0) {
      sb.z4(', ');
    }
    it.w4(sb);
    i = i + 1 | 0;
  }
  sb.z4('}');
  return sb.toString();
};
protoOf(InternalHashMap).m3 = function () {
  if (this.y3_1)
    throw UnsupportedOperationException_init_$Create$();
};
protoOf(InternalHashMap).k3 = function (entry) {
  var index = findKey(this, entry.a1());
  if (index < 0)
    return false;
  return equals(ensureNotNull(this.q3_1)[index], entry.b1());
};
protoOf(InternalHashMap).b5 = function (entry) {
  return this.k3(isInterface(entry, Entry) ? entry : THROW_CCE());
};
protoOf(InternalHashMap).o3 = function () {
  return new KeysItr(this);
};
protoOf(InternalHashMap).h3 = function () {
  return new EntriesItr(this);
};
function InternalMap() {
}
function LinkedHashMap_init_$Init$($this) {
  HashMap_init_$Init$_0($this);
  LinkedHashMap.call($this);
  return $this;
}
function LinkedHashMap_init_$Create$() {
  return LinkedHashMap_init_$Init$(objectCreate(protoOf(LinkedHashMap)));
}
function LinkedHashMap_init_$Init$_0(initialCapacity, $this) {
  HashMap_init_$Init$_2(initialCapacity, $this);
  LinkedHashMap.call($this);
  return $this;
}
function LinkedHashMap_init_$Create$_0(initialCapacity) {
  return LinkedHashMap_init_$Init$_0(initialCapacity, objectCreate(protoOf(LinkedHashMap)));
}
function LinkedHashMap() {
}
function LinkedHashSet_init_$Init$($this) {
  HashSet_init_$Init$_0($this);
  LinkedHashSet.call($this);
  return $this;
}
function LinkedHashSet_init_$Create$() {
  return LinkedHashSet_init_$Init$(objectCreate(protoOf(LinkedHashSet)));
}
function LinkedHashSet_init_$Init$_0(elements, $this) {
  HashSet_init_$Init$_1(elements, $this);
  LinkedHashSet.call($this);
  return $this;
}
function LinkedHashSet_init_$Create$_0(elements) {
  return LinkedHashSet_init_$Init$_0(elements, objectCreate(protoOf(LinkedHashSet)));
}
function LinkedHashSet_init_$Init$_1(initialCapacity, loadFactor, $this) {
  HashSet_init_$Init$_2(initialCapacity, loadFactor, $this);
  LinkedHashSet.call($this);
  return $this;
}
function LinkedHashSet_init_$Init$_2(initialCapacity, $this) {
  LinkedHashSet_init_$Init$_1(initialCapacity, 1.0, $this);
  return $this;
}
function LinkedHashSet_init_$Create$_1(initialCapacity) {
  return LinkedHashSet_init_$Init$_2(initialCapacity, objectCreate(protoOf(LinkedHashSet)));
}
protoOf(LinkedHashSet).u1 = function () {
  return this.n3_1.m3();
};
function LinkedHashSet() {
}
function RandomAccess() {
}
function UnsupportedOperationException_init_$Init$($this) {
  RuntimeException_init_$Init$($this);
  UnsupportedOperationException.call($this);
  return $this;
}
function UnsupportedOperationException_init_$Create$() {
  var tmp = UnsupportedOperationException_init_$Init$(objectCreate(protoOf(UnsupportedOperationException)));
  captureStack(tmp, UnsupportedOperationException_init_$Create$);
  return tmp;
}
function UnsupportedOperationException() {
  captureStack(this, UnsupportedOperationException);
}
function IllegalStateException_init_$Init$($this) {
  RuntimeException_init_$Init$($this);
  IllegalStateException.call($this);
  return $this;
}
function IllegalStateException_init_$Create$() {
  var tmp = IllegalStateException_init_$Init$(objectCreate(protoOf(IllegalStateException)));
  captureStack(tmp, IllegalStateException_init_$Create$);
  return tmp;
}
function IllegalStateException_init_$Init$_0(message, $this) {
  RuntimeException_init_$Init$_0(message, $this);
  IllegalStateException.call($this);
  return $this;
}
function IllegalStateException_init_$Create$_0(message) {
  var tmp = IllegalStateException_init_$Init$_0(message, objectCreate(protoOf(IllegalStateException)));
  captureStack(tmp, IllegalStateException_init_$Create$_0);
  return tmp;
}
function IllegalStateException() {
  captureStack(this, IllegalStateException);
}
function IllegalArgumentException_init_$Init$($this) {
  RuntimeException_init_$Init$($this);
  IllegalArgumentException.call($this);
  return $this;
}
function IllegalArgumentException_init_$Create$() {
  var tmp = IllegalArgumentException_init_$Init$(objectCreate(protoOf(IllegalArgumentException)));
  captureStack(tmp, IllegalArgumentException_init_$Create$);
  return tmp;
}
function IllegalArgumentException_init_$Init$_0(message, $this) {
  RuntimeException_init_$Init$_0(message, $this);
  IllegalArgumentException.call($this);
  return $this;
}
function IllegalArgumentException_init_$Create$_0(message) {
  var tmp = IllegalArgumentException_init_$Init$_0(message, objectCreate(protoOf(IllegalArgumentException)));
  captureStack(tmp, IllegalArgumentException_init_$Create$_0);
  return tmp;
}
function IllegalArgumentException() {
  captureStack(this, IllegalArgumentException);
}
function RuntimeException_init_$Init$($this) {
  Exception_init_$Init$($this);
  RuntimeException.call($this);
  return $this;
}
function RuntimeException_init_$Create$() {
  var tmp = RuntimeException_init_$Init$(objectCreate(protoOf(RuntimeException)));
  captureStack(tmp, RuntimeException_init_$Create$);
  return tmp;
}
function RuntimeException_init_$Init$_0(message, $this) {
  Exception_init_$Init$_0(message, $this);
  RuntimeException.call($this);
  return $this;
}
function RuntimeException_init_$Create$_0(message) {
  var tmp = RuntimeException_init_$Init$_0(message, objectCreate(protoOf(RuntimeException)));
  captureStack(tmp, RuntimeException_init_$Create$_0);
  return tmp;
}
function RuntimeException() {
  captureStack(this, RuntimeException);
}
function Exception_init_$Init$($this) {
  extendThrowable($this);
  Exception.call($this);
  return $this;
}
function Exception_init_$Create$() {
  var tmp = Exception_init_$Init$(objectCreate(protoOf(Exception)));
  captureStack(tmp, Exception_init_$Create$);
  return tmp;
}
function Exception_init_$Init$_0(message, $this) {
  extendThrowable($this, message);
  Exception.call($this);
  return $this;
}
function Exception_init_$Create$_0(message) {
  var tmp = Exception_init_$Init$_0(message, objectCreate(protoOf(Exception)));
  captureStack(tmp, Exception_init_$Create$_0);
  return tmp;
}
function Exception() {
  captureStack(this, Exception);
}
function NoSuchElementException_init_$Init$($this) {
  RuntimeException_init_$Init$($this);
  NoSuchElementException.call($this);
  return $this;
}
function NoSuchElementException_init_$Create$() {
  var tmp = NoSuchElementException_init_$Init$(objectCreate(protoOf(NoSuchElementException)));
  captureStack(tmp, NoSuchElementException_init_$Create$);
  return tmp;
}
function NoSuchElementException_init_$Init$_0(message, $this) {
  RuntimeException_init_$Init$_0(message, $this);
  NoSuchElementException.call($this);
  return $this;
}
function NoSuchElementException_init_$Create$_0(message) {
  var tmp = NoSuchElementException_init_$Init$_0(message, objectCreate(protoOf(NoSuchElementException)));
  captureStack(tmp, NoSuchElementException_init_$Create$_0);
  return tmp;
}
function NoSuchElementException() {
  captureStack(this, NoSuchElementException);
}
function IndexOutOfBoundsException_init_$Init$($this) {
  RuntimeException_init_$Init$($this);
  IndexOutOfBoundsException.call($this);
  return $this;
}
function IndexOutOfBoundsException_init_$Create$() {
  var tmp = IndexOutOfBoundsException_init_$Init$(objectCreate(protoOf(IndexOutOfBoundsException)));
  captureStack(tmp, IndexOutOfBoundsException_init_$Create$);
  return tmp;
}
function IndexOutOfBoundsException_init_$Init$_0(message, $this) {
  RuntimeException_init_$Init$_0(message, $this);
  IndexOutOfBoundsException.call($this);
  return $this;
}
function IndexOutOfBoundsException_init_$Create$_0(message) {
  var tmp = IndexOutOfBoundsException_init_$Init$_0(message, objectCreate(protoOf(IndexOutOfBoundsException)));
  captureStack(tmp, IndexOutOfBoundsException_init_$Create$_0);
  return tmp;
}
function IndexOutOfBoundsException() {
  captureStack(this, IndexOutOfBoundsException);
}
function ArithmeticException_init_$Init$($this) {
  RuntimeException_init_$Init$($this);
  ArithmeticException.call($this);
  return $this;
}
function ArithmeticException_init_$Create$() {
  var tmp = ArithmeticException_init_$Init$(objectCreate(protoOf(ArithmeticException)));
  captureStack(tmp, ArithmeticException_init_$Create$);
  return tmp;
}
function ArithmeticException_init_$Init$_0(message, $this) {
  RuntimeException_init_$Init$_0(message, $this);
  ArithmeticException.call($this);
  return $this;
}
function ArithmeticException_init_$Create$_0(message) {
  var tmp = ArithmeticException_init_$Init$_0(message, objectCreate(protoOf(ArithmeticException)));
  captureStack(tmp, ArithmeticException_init_$Create$_0);
  return tmp;
}
function ArithmeticException() {
  captureStack(this, ArithmeticException);
}
function ConcurrentModificationException_init_$Init$($this) {
  RuntimeException_init_$Init$($this);
  ConcurrentModificationException.call($this);
  return $this;
}
function ConcurrentModificationException_init_$Create$() {
  var tmp = ConcurrentModificationException_init_$Init$(objectCreate(protoOf(ConcurrentModificationException)));
  captureStack(tmp, ConcurrentModificationException_init_$Create$);
  return tmp;
}
function ConcurrentModificationException_init_$Init$_0(message, $this) {
  RuntimeException_init_$Init$_0(message, $this);
  ConcurrentModificationException.call($this);
  return $this;
}
function ConcurrentModificationException_init_$Create$_0(message) {
  var tmp = ConcurrentModificationException_init_$Init$_0(message, objectCreate(protoOf(ConcurrentModificationException)));
  captureStack(tmp, ConcurrentModificationException_init_$Create$_0);
  return tmp;
}
function ConcurrentModificationException() {
  captureStack(this, ConcurrentModificationException);
}
function NoWhenBranchMatchedException_init_$Init$($this) {
  RuntimeException_init_$Init$($this);
  NoWhenBranchMatchedException.call($this);
  return $this;
}
function NoWhenBranchMatchedException_init_$Create$() {
  var tmp = NoWhenBranchMatchedException_init_$Init$(objectCreate(protoOf(NoWhenBranchMatchedException)));
  captureStack(tmp, NoWhenBranchMatchedException_init_$Create$);
  return tmp;
}
function NoWhenBranchMatchedException() {
  captureStack(this, NoWhenBranchMatchedException);
}
function NullPointerException_init_$Init$($this) {
  RuntimeException_init_$Init$($this);
  NullPointerException.call($this);
  return $this;
}
function NullPointerException_init_$Create$() {
  var tmp = NullPointerException_init_$Init$(objectCreate(protoOf(NullPointerException)));
  captureStack(tmp, NullPointerException_init_$Create$);
  return tmp;
}
function NullPointerException() {
  captureStack(this, NullPointerException);
}
function ClassCastException_init_$Init$($this) {
  RuntimeException_init_$Init$($this);
  ClassCastException.call($this);
  return $this;
}
function ClassCastException_init_$Create$() {
  var tmp = ClassCastException_init_$Init$(objectCreate(protoOf(ClassCastException)));
  captureStack(tmp, ClassCastException_init_$Create$);
  return tmp;
}
function ClassCastException() {
  captureStack(this, ClassCastException);
}
function fillFrom(src, dst) {
  var srcLen = src.length;
  var dstLen = dst.length;
  var index = 0;
  // Inline function 'kotlin.js.unsafeCast' call
  var arr = dst;
  while (index < srcLen && index < dstLen) {
    var tmp = index;
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    arr[tmp] = src[_unary__edvuaz];
  }
  return dst;
}
function arrayCopyResize(source, newSize, defaultValue) {
  // Inline function 'kotlin.js.unsafeCast' call
  var result = source.slice(0, newSize);
  // Inline function 'kotlin.copyArrayType' call
  if (source.$type$ !== undefined) {
    result.$type$ = source.$type$;
  }
  var index = source.length;
  if (newSize > index) {
    // Inline function 'kotlin.js.asDynamic' call
    result.length = newSize;
    while (index < newSize) {
      var _unary__edvuaz = index;
      index = _unary__edvuaz + 1 | 0;
      result[_unary__edvuaz] = defaultValue;
    }
  }
  return result;
}
function abs_0(n) {
  return n < 0 ? -n | 0 : n;
}
function PrimitiveKClassImpl(jClass, givenSimpleName, isInstanceFunction) {
  KClassImpl.call(this);
  this.f5_1 = jClass;
  this.g5_1 = givenSimpleName;
  this.h5_1 = isInstanceFunction;
}
protoOf(PrimitiveKClassImpl).i5 = function () {
  return this.f5_1;
};
protoOf(PrimitiveKClassImpl).equals = function (other) {
  if (!(other instanceof PrimitiveKClassImpl))
    return false;
  return protoOf(KClassImpl).equals.call(this, other) && this.g5_1 === other.g5_1;
};
protoOf(PrimitiveKClassImpl).j5 = function () {
  return this.g5_1;
};
function KClassImpl() {
}
protoOf(KClassImpl).equals = function (other) {
  var tmp;
  if (other instanceof NothingKClassImpl) {
    tmp = false;
  } else {
    if (other instanceof KClassImpl) {
      tmp = equals(this.i5(), other.i5());
    } else {
      tmp = false;
    }
  }
  return tmp;
};
protoOf(KClassImpl).hashCode = function () {
  var tmp0_safe_receiver = this.j5();
  var tmp1_elvis_lhs = tmp0_safe_receiver == null ? null : getStringHashCode(tmp0_safe_receiver);
  return tmp1_elvis_lhs == null ? 0 : tmp1_elvis_lhs;
};
protoOf(KClassImpl).toString = function () {
  return 'class ' + this.j5();
};
function NothingKClassImpl() {
}
function StringBuilder_init_$Init$(capacity, $this) {
  StringBuilder_init_$Init$_0($this);
  return $this;
}
function StringBuilder_init_$Create$(capacity) {
  return StringBuilder_init_$Init$(capacity, objectCreate(protoOf(StringBuilder)));
}
function StringBuilder_init_$Init$_0($this) {
  StringBuilder.call($this, '');
  return $this;
}
function StringBuilder_init_$Create$_0() {
  return StringBuilder_init_$Init$_0(objectCreate(protoOf(StringBuilder)));
}
function StringBuilder(content) {
  this.x4_1 = content;
}
protoOf(StringBuilder).a = function () {
  // Inline function 'kotlin.js.asDynamic' call
  return this.x4_1.length;
};
protoOf(StringBuilder).b = function (index) {
  // Inline function 'kotlin.text.getOrElse' call
  var this_0 = this.x4_1;
  var tmp;
  if (0 <= index ? index <= (charSequenceLength(this_0) - 1 | 0) : false) {
    tmp = charSequenceGet(this_0, index);
  } else {
    throw IndexOutOfBoundsException_init_$Create$_0('index: ' + index + ', length: ' + this.a() + '}');
  }
  return tmp;
};
protoOf(StringBuilder).c = function (startIndex, endIndex) {
  return substring(this.x4_1, startIndex, endIndex);
};
protoOf(StringBuilder).a5 = function (value) {
  this.x4_1 = this.x4_1 + toString(value);
  return this;
};
protoOf(StringBuilder).f = function (value) {
  this.x4_1 = this.x4_1 + toString_0(value);
  return this;
};
protoOf(StringBuilder).y4 = function (value) {
  this.x4_1 = this.x4_1 + toString_0(value);
  return this;
};
protoOf(StringBuilder).z4 = function (value) {
  var tmp = this;
  var tmp_0 = this.x4_1;
  tmp.x4_1 = tmp_0 + (value == null ? 'null' : value);
  return this;
};
protoOf(StringBuilder).toString = function () {
  return this.x4_1;
};
function uppercaseChar(_this__u8e3s4) {
  // Inline function 'kotlin.text.uppercase' call
  // Inline function 'kotlin.js.asDynamic' call
  // Inline function 'kotlin.js.unsafeCast' call
  var uppercase = toString(_this__u8e3s4).toUpperCase();
  return uppercase.length > 1 ? _this__u8e3s4 : charCodeAt(uppercase, 0);
}
function isLowSurrogate(_this__u8e3s4) {
  return _Char___init__impl__6a9atx(56320) <= _this__u8e3s4 ? _this__u8e3s4 <= _Char___init__impl__6a9atx(57343) : false;
}
function isHighSurrogate(_this__u8e3s4) {
  return _Char___init__impl__6a9atx(55296) <= _this__u8e3s4 ? _this__u8e3s4 <= _Char___init__impl__6a9atx(56319) : false;
}
function isWhitespace(_this__u8e3s4) {
  return isWhitespaceImpl(_this__u8e3s4);
}
var STRING_CASE_INSENSITIVE_ORDER;
function substring(_this__u8e3s4, startIndex, endIndex) {
  _init_properties_stringJs_kt__bg7zye();
  // Inline function 'kotlin.js.asDynamic' call
  return _this__u8e3s4.substring(startIndex, endIndex);
}
function compareTo_0(_this__u8e3s4, other, ignoreCase) {
  ignoreCase = ignoreCase === VOID ? false : ignoreCase;
  _init_properties_stringJs_kt__bg7zye();
  if (ignoreCase) {
    var n1 = _this__u8e3s4.length;
    var n2 = other.length;
    // Inline function 'kotlin.comparisons.minOf' call
    var min = Math.min(n1, n2);
    if (min === 0)
      return n1 - n2 | 0;
    var inductionVariable = 0;
    if (inductionVariable < min)
      do {
        var index = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        var thisChar = charCodeAt(_this__u8e3s4, index);
        var otherChar = charCodeAt(other, index);
        if (!(thisChar === otherChar)) {
          thisChar = uppercaseChar(thisChar);
          otherChar = uppercaseChar(otherChar);
          if (!(thisChar === otherChar)) {
            // Inline function 'kotlin.text.lowercaseChar' call
            // Inline function 'kotlin.text.lowercase' call
            var this_0 = thisChar;
            // Inline function 'kotlin.js.asDynamic' call
            // Inline function 'kotlin.js.unsafeCast' call
            var tmp$ret$2 = toString(this_0).toLowerCase();
            thisChar = charCodeAt(tmp$ret$2, 0);
            // Inline function 'kotlin.text.lowercaseChar' call
            // Inline function 'kotlin.text.lowercase' call
            var this_1 = otherChar;
            // Inline function 'kotlin.js.asDynamic' call
            // Inline function 'kotlin.js.unsafeCast' call
            var tmp$ret$6 = toString(this_1).toLowerCase();
            otherChar = charCodeAt(tmp$ret$6, 0);
            if (!(thisChar === otherChar)) {
              return Char__compareTo_impl_ypi4mb(thisChar, otherChar);
            }
          }
        }
      }
       while (inductionVariable < min);
    return n1 - n2 | 0;
  } else {
    return compareTo(_this__u8e3s4, other);
  }
}
function sam$kotlin_Comparator$0(function_0) {
  this.k5_1 = function_0;
}
protoOf(sam$kotlin_Comparator$0).l5 = function (a, b) {
  return this.k5_1(a, b);
};
protoOf(sam$kotlin_Comparator$0).compare = function (a, b) {
  return this.l5(a, b);
};
protoOf(sam$kotlin_Comparator$0).p1 = function () {
  return this.k5_1;
};
protoOf(sam$kotlin_Comparator$0).equals = function (other) {
  var tmp;
  if (!(other == null) ? isInterface(other, Comparator) : false) {
    var tmp_0;
    if (!(other == null) ? isInterface(other, FunctionAdapter) : false) {
      tmp_0 = equals(this.p1(), other.p1());
    } else {
      tmp_0 = false;
    }
    tmp = tmp_0;
  } else {
    tmp = false;
  }
  return tmp;
};
protoOf(sam$kotlin_Comparator$0).hashCode = function () {
  return hashCode_0(this.p1());
};
function STRING_CASE_INSENSITIVE_ORDER$lambda(a, b) {
  _init_properties_stringJs_kt__bg7zye();
  return compareTo_0(a, b, true);
}
var properties_initialized_stringJs_kt_nta8o4;
function _init_properties_stringJs_kt__bg7zye() {
  if (!properties_initialized_stringJs_kt_nta8o4) {
    properties_initialized_stringJs_kt_nta8o4 = true;
    var tmp = STRING_CASE_INSENSITIVE_ORDER$lambda;
    STRING_CASE_INSENSITIVE_ORDER = new sam$kotlin_Comparator$0(tmp);
  }
}
function regionMatches(_this__u8e3s4, thisOffset, other, otherOffset, length, ignoreCase) {
  ignoreCase = ignoreCase === VOID ? false : ignoreCase;
  return regionMatchesImpl(_this__u8e3s4, thisOffset, other, otherOffset, length, ignoreCase);
}
function AbstractCollection$toString$lambda(this$0) {
  return function (it) {
    return it === this$0 ? '(this Collection)' : toString_0(it);
  };
}
function AbstractCollection() {
}
protoOf(AbstractCollection).w = function (element) {
  var tmp$ret$0;
  $l$block_0: {
    // Inline function 'kotlin.collections.any' call
    var tmp;
    if (isInterface(this, Collection)) {
      tmp = this.p();
    } else {
      tmp = false;
    }
    if (tmp) {
      tmp$ret$0 = false;
      break $l$block_0;
    }
    var _iterator__ex2g4s = this.g();
    while (_iterator__ex2g4s.h()) {
      var element_0 = _iterator__ex2g4s.i();
      if (equals(element_0, element)) {
        tmp$ret$0 = true;
        break $l$block_0;
      }
    }
    tmp$ret$0 = false;
  }
  return tmp$ret$0;
};
protoOf(AbstractCollection).z = function (elements) {
  var tmp$ret$0;
  $l$block_0: {
    // Inline function 'kotlin.collections.all' call
    var tmp;
    if (isInterface(elements, Collection)) {
      tmp = elements.p();
    } else {
      tmp = false;
    }
    if (tmp) {
      tmp$ret$0 = true;
      break $l$block_0;
    }
    var _iterator__ex2g4s = elements.g();
    while (_iterator__ex2g4s.h()) {
      var element = _iterator__ex2g4s.i();
      if (!this.w(element)) {
        tmp$ret$0 = false;
        break $l$block_0;
      }
    }
    tmp$ret$0 = true;
  }
  return tmp$ret$0;
};
protoOf(AbstractCollection).p = function () {
  return this.j() === 0;
};
protoOf(AbstractCollection).toString = function () {
  return joinToString_0(this, ', ', '[', ']', VOID, VOID, AbstractCollection$toString$lambda(this));
};
protoOf(AbstractCollection).toArray = function () {
  return collectionToArray(this);
};
function IteratorImpl_0($outer) {
  this.n5_1 = $outer;
  this.m5_1 = 0;
}
protoOf(IteratorImpl_0).h = function () {
  return this.m5_1 < this.n5_1.j();
};
protoOf(IteratorImpl_0).i = function () {
  if (!this.h())
    throw NoSuchElementException_init_$Create$();
  var _unary__edvuaz = this.m5_1;
  this.m5_1 = _unary__edvuaz + 1 | 0;
  return this.n5_1.o(_unary__edvuaz);
};
function ListIteratorImpl_0($outer, index) {
  this.q5_1 = $outer;
  IteratorImpl_0.call(this, $outer);
  Companion_instance_3.f2(index, this.q5_1.j());
  this.m5_1 = index;
}
protoOf(ListIteratorImpl_0).g2 = function () {
  return this.m5_1 > 0;
};
protoOf(ListIteratorImpl_0).h2 = function () {
  if (!this.g2())
    throw NoSuchElementException_init_$Create$();
  this.m5_1 = this.m5_1 - 1 | 0;
  return this.q5_1.o(this.m5_1);
};
function Companion_3() {
  this.q1_1 = 2147483639;
}
protoOf(Companion_3).w2 = function (index, size) {
  if (index < 0 || index >= size) {
    throw IndexOutOfBoundsException_init_$Create$_0('index: ' + index + ', size: ' + size);
  }
};
protoOf(Companion_3).f2 = function (index, size) {
  if (index < 0 || index > size) {
    throw IndexOutOfBoundsException_init_$Create$_0('index: ' + index + ', size: ' + size);
  }
};
protoOf(Companion_3).r1 = function (fromIndex, toIndex, size) {
  if (fromIndex < 0 || toIndex > size) {
    throw IndexOutOfBoundsException_init_$Create$_0('fromIndex: ' + fromIndex + ', toIndex: ' + toIndex + ', size: ' + size);
  }
  if (fromIndex > toIndex) {
    throw IllegalArgumentException_init_$Create$_0('fromIndex: ' + fromIndex + ' > toIndex: ' + toIndex);
  }
};
protoOf(Companion_3).c4 = function (oldCapacity, minCapacity) {
  var newCapacity = oldCapacity + (oldCapacity >> 1) | 0;
  if ((newCapacity - minCapacity | 0) < 0)
    newCapacity = minCapacity;
  if ((newCapacity - 2147483639 | 0) > 0)
    newCapacity = minCapacity > 2147483639 ? 2147483647 : 2147483639;
  return newCapacity;
};
protoOf(Companion_3).k2 = function (c) {
  var hashCode = 1;
  var _iterator__ex2g4s = c.g();
  while (_iterator__ex2g4s.h()) {
    var e = _iterator__ex2g4s.i();
    var tmp = imul_0(31, hashCode);
    var tmp1_elvis_lhs = e == null ? null : hashCode_0(e);
    hashCode = tmp + (tmp1_elvis_lhs == null ? 0 : tmp1_elvis_lhs) | 0;
  }
  return hashCode;
};
protoOf(Companion_3).j2 = function (c, other) {
  if (!(c.j() === other.j()))
    return false;
  var otherIterator = other.g();
  var _iterator__ex2g4s = c.g();
  while (_iterator__ex2g4s.h()) {
    var elem = _iterator__ex2g4s.i();
    var elemOther = otherIterator.i();
    if (!equals(elem, elemOther)) {
      return false;
    }
  }
  return true;
};
var Companion_instance_3;
function Companion_getInstance_3() {
  return Companion_instance_3;
}
function AbstractList() {
  AbstractCollection.call(this);
}
protoOf(AbstractList).g = function () {
  return new IteratorImpl_0(this);
};
protoOf(AbstractList).y = function (element) {
  var tmp$ret$0;
  $l$block: {
    // Inline function 'kotlin.collections.indexOfFirst' call
    var index = 0;
    var _iterator__ex2g4s = this.g();
    while (_iterator__ex2g4s.h()) {
      var item = _iterator__ex2g4s.i();
      if (equals(item, element)) {
        tmp$ret$0 = index;
        break $l$block;
      }
      index = index + 1 | 0;
    }
    tmp$ret$0 = -1;
  }
  return tmp$ret$0;
};
protoOf(AbstractList).k = function (index) {
  return new ListIteratorImpl_0(this, index);
};
protoOf(AbstractList).equals = function (other) {
  if (other === this)
    return true;
  if (!(!(other == null) ? isInterface(other, KtList) : false))
    return false;
  return Companion_instance_3.j2(this, other);
};
protoOf(AbstractList).hashCode = function () {
  return Companion_instance_3.k2(this);
};
function toString_2($this, entry) {
  return toString_3($this, entry.a1()) + '=' + toString_3($this, entry.b1());
}
function toString_3($this, o) {
  return o === $this ? '(this Map)' : toString_0(o);
}
function implFindEntry($this, key) {
  var tmp0 = $this.e1();
  var tmp$ret$0;
  $l$block: {
    // Inline function 'kotlin.collections.firstOrNull' call
    var _iterator__ex2g4s = tmp0.g();
    while (_iterator__ex2g4s.h()) {
      var element = _iterator__ex2g4s.i();
      if (equals(element.a1(), key)) {
        tmp$ret$0 = element;
        break $l$block;
      }
    }
    tmp$ret$0 = null;
  }
  return tmp$ret$0;
}
function Companion_4() {
}
var Companion_instance_4;
function Companion_getInstance_4() {
  return Companion_instance_4;
}
function AbstractMap$toString$lambda(this$0) {
  return function (it) {
    return toString_2(this$0, it);
  };
}
function AbstractMap() {
  this.q2_1 = null;
  this.r2_1 = null;
}
protoOf(AbstractMap).c1 = function (key) {
  return !(implFindEntry(this, key) == null);
};
protoOf(AbstractMap).s2 = function (entry) {
  if (!(!(entry == null) ? isInterface(entry, Entry) : false))
    return false;
  var key = entry.a1();
  var value = entry.b1();
  // Inline function 'kotlin.collections.get' call
  var ourValue = (isInterface(this, KtMap) ? this : THROW_CCE()).d1(key);
  if (!equals(value, ourValue)) {
    return false;
  }
  var tmp;
  if (ourValue == null) {
    // Inline function 'kotlin.collections.containsKey' call
    tmp = !(isInterface(this, KtMap) ? this : THROW_CCE()).c1(key);
  } else {
    tmp = false;
  }
  if (tmp) {
    return false;
  }
  return true;
};
protoOf(AbstractMap).equals = function (other) {
  if (other === this)
    return true;
  if (!(!(other == null) ? isInterface(other, KtMap) : false))
    return false;
  if (!(this.j() === other.j()))
    return false;
  var tmp0 = other.e1();
  var tmp$ret$0;
  $l$block_0: {
    // Inline function 'kotlin.collections.all' call
    var tmp;
    if (isInterface(tmp0, Collection)) {
      tmp = tmp0.p();
    } else {
      tmp = false;
    }
    if (tmp) {
      tmp$ret$0 = true;
      break $l$block_0;
    }
    var _iterator__ex2g4s = tmp0.g();
    while (_iterator__ex2g4s.h()) {
      var element = _iterator__ex2g4s.i();
      if (!this.s2(element)) {
        tmp$ret$0 = false;
        break $l$block_0;
      }
    }
    tmp$ret$0 = true;
  }
  return tmp$ret$0;
};
protoOf(AbstractMap).d1 = function (key) {
  var tmp0_safe_receiver = implFindEntry(this, key);
  return tmp0_safe_receiver == null ? null : tmp0_safe_receiver.b1();
};
protoOf(AbstractMap).hashCode = function () {
  return hashCode_0(this.e1());
};
protoOf(AbstractMap).p = function () {
  return this.j() === 0;
};
protoOf(AbstractMap).j = function () {
  return this.e1().j();
};
protoOf(AbstractMap).toString = function () {
  var tmp = this.e1();
  return joinToString_0(tmp, ', ', '{', '}', VOID, VOID, AbstractMap$toString$lambda(this));
};
function Companion_5() {
}
protoOf(Companion_5).u2 = function (c) {
  var hashCode = 0;
  var _iterator__ex2g4s = c.g();
  while (_iterator__ex2g4s.h()) {
    var element = _iterator__ex2g4s.i();
    var tmp = hashCode;
    var tmp1_elvis_lhs = element == null ? null : hashCode_0(element);
    hashCode = tmp + (tmp1_elvis_lhs == null ? 0 : tmp1_elvis_lhs) | 0;
  }
  return hashCode;
};
protoOf(Companion_5).t2 = function (c, other) {
  if (!(c.j() === other.j()))
    return false;
  return c.z(other);
};
var Companion_instance_5;
function Companion_getInstance_5() {
  return Companion_instance_5;
}
function ArrayDeque_init_$Init$($this) {
  AbstractMutableList.call($this);
  ArrayDeque.call($this);
  $this.t5_1 = Companion_getInstance_6().v5_1;
  return $this;
}
function ArrayDeque_init_$Create$() {
  return ArrayDeque_init_$Init$(objectCreate(protoOf(ArrayDeque)));
}
function ensureCapacity_0($this, minCapacity) {
  if (minCapacity < 0)
    throw IllegalStateException_init_$Create$_0('Deque is too big.');
  if (minCapacity <= $this.t5_1.length)
    return Unit_instance;
  if ($this.t5_1 === Companion_getInstance_6().v5_1) {
    var tmp = $this;
    // Inline function 'kotlin.arrayOfNulls' call
    var size = coerceAtLeast(minCapacity, 10);
    tmp.t5_1 = Array(size);
    return Unit_instance;
  }
  var newCapacity = Companion_instance_3.c4($this.t5_1.length, minCapacity);
  copyElements($this, newCapacity);
}
function copyElements($this, newCapacity) {
  // Inline function 'kotlin.arrayOfNulls' call
  var newElements = Array(newCapacity);
  var tmp0 = $this.t5_1;
  var tmp6 = $this.s5_1;
  // Inline function 'kotlin.collections.copyInto' call
  var endIndex = $this.t5_1.length;
  arrayCopy(tmp0, newElements, 0, tmp6, endIndex);
  var tmp0_0 = $this.t5_1;
  var tmp4 = $this.t5_1.length - $this.s5_1 | 0;
  // Inline function 'kotlin.collections.copyInto' call
  var endIndex_0 = $this.s5_1;
  arrayCopy(tmp0_0, newElements, tmp4, 0, endIndex_0);
  $this.s5_1 = 0;
  $this.t5_1 = newElements;
}
function positiveMod($this, index) {
  return index >= $this.t5_1.length ? index - $this.t5_1.length | 0 : index;
}
function incremented($this, index) {
  return index === get_lastIndex_0($this.t5_1) ? 0 : index + 1 | 0;
}
function decremented($this, index) {
  return index === 0 ? get_lastIndex_0($this.t5_1) : index - 1 | 0;
}
function copyCollectionElements($this, internalIndex, elements) {
  var iterator = elements.g();
  var inductionVariable = internalIndex;
  var last = $this.t5_1.length;
  if (inductionVariable < last)
    $l$loop: do {
      var index = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      if (!iterator.h())
        break $l$loop;
      $this.t5_1[index] = iterator.i();
    }
     while (inductionVariable < last);
  var inductionVariable_0 = 0;
  var last_0 = $this.s5_1;
  if (inductionVariable_0 < last_0)
    $l$loop_0: do {
      var index_0 = inductionVariable_0;
      inductionVariable_0 = inductionVariable_0 + 1 | 0;
      if (!iterator.h())
        break $l$loop_0;
      $this.t5_1[index_0] = iterator.i();
    }
     while (inductionVariable_0 < last_0);
  $this.u5_1 = $this.u5_1 + elements.j() | 0;
}
function registerModification_0($this) {
  $this.z1_1 = $this.z1_1 + 1 | 0;
}
function Companion_6() {
  Companion_instance_6 = this;
  var tmp = this;
  // Inline function 'kotlin.emptyArray' call
  tmp.v5_1 = [];
  this.w5_1 = 10;
}
var Companion_instance_6;
function Companion_getInstance_6() {
  if (Companion_instance_6 == null)
    new Companion_6();
  return Companion_instance_6;
}
protoOf(ArrayDeque).j = function () {
  return this.u5_1;
};
protoOf(ArrayDeque).p = function () {
  return this.u5_1 === 0;
};
protoOf(ArrayDeque).x5 = function (element) {
  registerModification_0(this);
  ensureCapacity_0(this, this.u5_1 + 1 | 0);
  this.s5_1 = decremented(this, this.s5_1);
  this.t5_1[this.s5_1] = element;
  this.u5_1 = this.u5_1 + 1 | 0;
};
protoOf(ArrayDeque).y5 = function (element) {
  registerModification_0(this);
  ensureCapacity_0(this, this.u5_1 + 1 | 0);
  var tmp = this.t5_1;
  // Inline function 'kotlin.collections.ArrayDeque.internalIndex' call
  var index = this.u5_1;
  tmp[positiveMod(this, this.s5_1 + index | 0)] = element;
  this.u5_1 = this.u5_1 + 1 | 0;
};
protoOf(ArrayDeque).z5 = function () {
  if (this.p())
    throw NoSuchElementException_init_$Create$_0('ArrayDeque is empty.');
  registerModification_0(this);
  // Inline function 'kotlin.collections.ArrayDeque.internalGet' call
  var internalIndex = this.s5_1;
  var element = this.t5_1[internalIndex];
  this.t5_1[this.s5_1] = null;
  this.s5_1 = incremented(this, this.s5_1);
  this.u5_1 = this.u5_1 - 1 | 0;
  return element;
};
protoOf(ArrayDeque).a6 = function () {
  if (this.p())
    throw NoSuchElementException_init_$Create$_0('ArrayDeque is empty.');
  registerModification_0(this);
  // Inline function 'kotlin.collections.ArrayDeque.internalIndex' call
  var index = get_lastIndex_1(this);
  var internalLastIndex = positiveMod(this, this.s5_1 + index | 0);
  // Inline function 'kotlin.collections.ArrayDeque.internalGet' call
  var element = this.t5_1[internalLastIndex];
  this.t5_1[internalLastIndex] = null;
  this.u5_1 = this.u5_1 - 1 | 0;
  return element;
};
protoOf(ArrayDeque).e = function (element) {
  this.y5(element);
  return true;
};
protoOf(ArrayDeque).i2 = function (index, element) {
  Companion_instance_3.f2(index, this.u5_1);
  if (index === this.u5_1) {
    this.y5(element);
    return Unit_instance;
  } else if (index === 0) {
    this.x5(element);
    return Unit_instance;
  }
  registerModification_0(this);
  ensureCapacity_0(this, this.u5_1 + 1 | 0);
  // Inline function 'kotlin.collections.ArrayDeque.internalIndex' call
  var internalIndex = positiveMod(this, this.s5_1 + index | 0);
  if (index < (this.u5_1 + 1 | 0) >> 1) {
    var decrementedInternalIndex = decremented(this, internalIndex);
    var decrementedHead = decremented(this, this.s5_1);
    if (decrementedInternalIndex >= this.s5_1) {
      this.t5_1[decrementedHead] = this.t5_1[this.s5_1];
      var tmp0 = this.t5_1;
      var tmp2 = this.t5_1;
      var tmp4 = this.s5_1;
      var tmp6 = this.s5_1 + 1 | 0;
      // Inline function 'kotlin.collections.copyInto' call
      var endIndex = decrementedInternalIndex + 1 | 0;
      arrayCopy(tmp0, tmp2, tmp4, tmp6, endIndex);
    } else {
      var tmp0_0 = this.t5_1;
      var tmp2_0 = this.t5_1;
      var tmp4_0 = this.s5_1 - 1 | 0;
      var tmp6_0 = this.s5_1;
      // Inline function 'kotlin.collections.copyInto' call
      var endIndex_0 = this.t5_1.length;
      arrayCopy(tmp0_0, tmp2_0, tmp4_0, tmp6_0, endIndex_0);
      this.t5_1[this.t5_1.length - 1 | 0] = this.t5_1[0];
      var tmp0_1 = this.t5_1;
      var tmp2_1 = this.t5_1;
      // Inline function 'kotlin.collections.copyInto' call
      var endIndex_1 = decrementedInternalIndex + 1 | 0;
      arrayCopy(tmp0_1, tmp2_1, 0, 1, endIndex_1);
    }
    this.t5_1[decrementedInternalIndex] = element;
    this.s5_1 = decrementedHead;
  } else {
    // Inline function 'kotlin.collections.ArrayDeque.internalIndex' call
    var index_0 = this.u5_1;
    var tail = positiveMod(this, this.s5_1 + index_0 | 0);
    if (internalIndex < tail) {
      var tmp0_2 = this.t5_1;
      var tmp2_2 = this.t5_1;
      // Inline function 'kotlin.collections.copyInto' call
      var destinationOffset = internalIndex + 1 | 0;
      arrayCopy(tmp0_2, tmp2_2, destinationOffset, internalIndex, tail);
    } else {
      var tmp0_3 = this.t5_1;
      // Inline function 'kotlin.collections.copyInto' call
      var destination = this.t5_1;
      arrayCopy(tmp0_3, destination, 1, 0, tail);
      this.t5_1[0] = this.t5_1[this.t5_1.length - 1 | 0];
      var tmp0_4 = this.t5_1;
      var tmp2_3 = this.t5_1;
      var tmp4_1 = internalIndex + 1 | 0;
      // Inline function 'kotlin.collections.copyInto' call
      var endIndex_2 = this.t5_1.length - 1 | 0;
      arrayCopy(tmp0_4, tmp2_3, tmp4_1, internalIndex, endIndex_2);
    }
    this.t5_1[internalIndex] = element;
  }
  this.u5_1 = this.u5_1 + 1 | 0;
};
protoOf(ArrayDeque).t1 = function (elements) {
  if (elements.p())
    return false;
  registerModification_0(this);
  ensureCapacity_0(this, this.u5_1 + elements.j() | 0);
  // Inline function 'kotlin.collections.ArrayDeque.internalIndex' call
  var index = this.u5_1;
  var tmp$ret$0 = positiveMod(this, this.s5_1 + index | 0);
  copyCollectionElements(this, tmp$ret$0, elements);
  return true;
};
protoOf(ArrayDeque).o = function (index) {
  Companion_instance_3.w2(index, this.u5_1);
  // Inline function 'kotlin.collections.ArrayDeque.internalIndex' call
  // Inline function 'kotlin.collections.ArrayDeque.internalGet' call
  var internalIndex = positiveMod(this, this.s5_1 + index | 0);
  return this.t5_1[internalIndex];
};
protoOf(ArrayDeque).s1 = function (index, element) {
  Companion_instance_3.w2(index, this.u5_1);
  // Inline function 'kotlin.collections.ArrayDeque.internalIndex' call
  var internalIndex = positiveMod(this, this.s5_1 + index | 0);
  // Inline function 'kotlin.collections.ArrayDeque.internalGet' call
  var oldElement = this.t5_1[internalIndex];
  this.t5_1[internalIndex] = element;
  return oldElement;
};
protoOf(ArrayDeque).w = function (element) {
  return !(this.y(element) === -1);
};
protoOf(ArrayDeque).y = function (element) {
  // Inline function 'kotlin.collections.ArrayDeque.internalIndex' call
  var index = this.u5_1;
  var tail = positiveMod(this, this.s5_1 + index | 0);
  if (this.s5_1 < tail) {
    var inductionVariable = this.s5_1;
    if (inductionVariable < tail)
      do {
        var index_0 = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        if (equals(element, this.t5_1[index_0]))
          return index_0 - this.s5_1 | 0;
      }
       while (inductionVariable < tail);
  } else {
    var tmp;
    // Inline function 'kotlin.collections.isNotEmpty' call
    if (!this.p()) {
      tmp = this.s5_1 >= tail;
    } else {
      tmp = false;
    }
    if (tmp) {
      var inductionVariable_0 = this.s5_1;
      var last = this.t5_1.length;
      if (inductionVariable_0 < last)
        do {
          var index_1 = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          if (equals(element, this.t5_1[index_1]))
            return index_1 - this.s5_1 | 0;
        }
         while (inductionVariable_0 < last);
      var inductionVariable_1 = 0;
      if (inductionVariable_1 < tail)
        do {
          var index_2 = inductionVariable_1;
          inductionVariable_1 = inductionVariable_1 + 1 | 0;
          if (equals(element, this.t5_1[index_2]))
            return (index_2 + this.t5_1.length | 0) - this.s5_1 | 0;
        }
         while (inductionVariable_1 < tail);
    }
  }
  return -1;
};
protoOf(ArrayDeque).a2 = function (index) {
  Companion_instance_3.w2(index, this.u5_1);
  if (index === get_lastIndex_1(this)) {
    return this.a6();
  } else if (index === 0) {
    return this.z5();
  }
  registerModification_0(this);
  // Inline function 'kotlin.collections.ArrayDeque.internalIndex' call
  var internalIndex = positiveMod(this, this.s5_1 + index | 0);
  // Inline function 'kotlin.collections.ArrayDeque.internalGet' call
  var element = this.t5_1[internalIndex];
  if (index < this.u5_1 >> 1) {
    if (internalIndex >= this.s5_1) {
      var tmp0 = this.t5_1;
      var tmp2 = this.t5_1;
      var tmp4 = this.s5_1 + 1 | 0;
      // Inline function 'kotlin.collections.copyInto' call
      var startIndex = this.s5_1;
      arrayCopy(tmp0, tmp2, tmp4, startIndex, internalIndex);
    } else {
      var tmp0_0 = this.t5_1;
      // Inline function 'kotlin.collections.copyInto' call
      var destination = this.t5_1;
      arrayCopy(tmp0_0, destination, 1, 0, internalIndex);
      this.t5_1[0] = this.t5_1[this.t5_1.length - 1 | 0];
      var tmp0_1 = this.t5_1;
      var tmp2_0 = this.t5_1;
      var tmp4_0 = this.s5_1 + 1 | 0;
      var tmp6 = this.s5_1;
      // Inline function 'kotlin.collections.copyInto' call
      var endIndex = this.t5_1.length - 1 | 0;
      arrayCopy(tmp0_1, tmp2_0, tmp4_0, tmp6, endIndex);
    }
    this.t5_1[this.s5_1] = null;
    this.s5_1 = incremented(this, this.s5_1);
  } else {
    // Inline function 'kotlin.collections.ArrayDeque.internalIndex' call
    var index_0 = get_lastIndex_1(this);
    var internalLastIndex = positiveMod(this, this.s5_1 + index_0 | 0);
    if (internalIndex <= internalLastIndex) {
      var tmp0_2 = this.t5_1;
      var tmp2_1 = this.t5_1;
      var tmp6_0 = internalIndex + 1 | 0;
      // Inline function 'kotlin.collections.copyInto' call
      var endIndex_0 = internalLastIndex + 1 | 0;
      arrayCopy(tmp0_2, tmp2_1, internalIndex, tmp6_0, endIndex_0);
    } else {
      var tmp0_3 = this.t5_1;
      var tmp2_2 = this.t5_1;
      var tmp6_1 = internalIndex + 1 | 0;
      // Inline function 'kotlin.collections.copyInto' call
      var endIndex_1 = this.t5_1.length;
      arrayCopy(tmp0_3, tmp2_2, internalIndex, tmp6_1, endIndex_1);
      this.t5_1[this.t5_1.length - 1 | 0] = this.t5_1[0];
      var tmp0_4 = this.t5_1;
      var tmp2_3 = this.t5_1;
      // Inline function 'kotlin.collections.copyInto' call
      var endIndex_2 = internalLastIndex + 1 | 0;
      arrayCopy(tmp0_4, tmp2_3, 0, 1, endIndex_2);
    }
    this.t5_1[internalLastIndex] = null;
  }
  this.u5_1 = this.u5_1 - 1 | 0;
  return element;
};
protoOf(ArrayDeque).b6 = function (array) {
  var tmp = array.length >= this.u5_1 ? array : arrayOfNulls(array, this.u5_1);
  var dest = isArray(tmp) ? tmp : THROW_CCE();
  // Inline function 'kotlin.collections.ArrayDeque.internalIndex' call
  var index = this.u5_1;
  var tail = positiveMod(this, this.s5_1 + index | 0);
  if (this.s5_1 < tail) {
    var tmp0 = this.t5_1;
    // Inline function 'kotlin.collections.copyInto' call
    var startIndex = this.s5_1;
    arrayCopy(tmp0, dest, 0, startIndex, tail);
  } else {
    // Inline function 'kotlin.collections.isNotEmpty' call
    if (!this.p()) {
      var tmp0_0 = this.t5_1;
      var tmp6 = this.s5_1;
      // Inline function 'kotlin.collections.copyInto' call
      var endIndex = this.t5_1.length;
      arrayCopy(tmp0_0, dest, 0, tmp6, endIndex);
      var tmp0_1 = this.t5_1;
      // Inline function 'kotlin.collections.copyInto' call
      var destinationOffset = this.t5_1.length - this.s5_1 | 0;
      arrayCopy(tmp0_1, dest, destinationOffset, 0, tail);
    }
  }
  var tmp_0 = terminateCollectionToArray(this.u5_1, dest);
  return isArray(tmp_0) ? tmp_0 : THROW_CCE();
};
protoOf(ArrayDeque).x2 = function () {
  // Inline function 'kotlin.arrayOfNulls' call
  var size = this.u5_1;
  var tmp$ret$0 = Array(size);
  return this.b6(tmp$ret$0);
};
protoOf(ArrayDeque).toArray = function () {
  return this.x2();
};
function ArrayDeque() {
  Companion_getInstance_6();
  this.s5_1 = 0;
  this.u5_1 = 0;
}
function collectionToArrayCommonImpl(collection) {
  if (collection.p()) {
    // Inline function 'kotlin.emptyArray' call
    return [];
  }
  // Inline function 'kotlin.arrayOfNulls' call
  var size = collection.j();
  var destination = Array(size);
  var iterator = collection.g();
  var index = 0;
  while (iterator.h()) {
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    destination[_unary__edvuaz] = iterator.i();
  }
  return destination;
}
function get_lastIndex_1(_this__u8e3s4) {
  return _this__u8e3s4.j() - 1 | 0;
}
function listOf_0(elements) {
  return elements.length > 0 ? asList(elements) : emptyList();
}
function get_indices_0(_this__u8e3s4) {
  return numberRangeToNumber(0, _this__u8e3s4.j() - 1 | 0);
}
function emptyList() {
  return EmptyList_getInstance();
}
function arrayListOf(elements) {
  var tmp;
  if (elements.length === 0) {
    tmp = ArrayList_init_$Create$();
  } else {
    // Inline function 'kotlin.collections.asArrayList' call
    // Inline function 'kotlin.js.unsafeCast' call
    // Inline function 'kotlin.js.asDynamic' call
    tmp = new ArrayList(elements);
  }
  return tmp;
}
function throwIndexOverflow() {
  throw ArithmeticException_init_$Create$_0('Index overflow has happened.');
}
function EmptyList() {
  EmptyList_instance = this;
  this.c6_1 = new Long(-1478467534, -1720727600);
}
protoOf(EmptyList).equals = function (other) {
  var tmp;
  if (!(other == null) ? isInterface(other, KtList) : false) {
    tmp = other.p();
  } else {
    tmp = false;
  }
  return tmp;
};
protoOf(EmptyList).hashCode = function () {
  return 1;
};
protoOf(EmptyList).toString = function () {
  return '[]';
};
protoOf(EmptyList).j = function () {
  return 0;
};
protoOf(EmptyList).p = function () {
  return true;
};
protoOf(EmptyList).d6 = function (element) {
  return false;
};
protoOf(EmptyList).w = function (element) {
  if (!false)
    return false;
  var tmp;
  if (false) {
    tmp = element;
  } else {
    tmp = THROW_CCE();
  }
  return this.d6(tmp);
};
protoOf(EmptyList).o = function (index) {
  throw IndexOutOfBoundsException_init_$Create$_0("Empty list doesn't contain element at index " + index + '.');
};
protoOf(EmptyList).e6 = function (element) {
  return -1;
};
protoOf(EmptyList).y = function (element) {
  if (!false)
    return -1;
  var tmp;
  if (false) {
    tmp = element;
  } else {
    tmp = THROW_CCE();
  }
  return this.e6(tmp);
};
protoOf(EmptyList).g = function () {
  return EmptyIterator_instance;
};
protoOf(EmptyList).k = function (index) {
  if (!(index === 0))
    throw IndexOutOfBoundsException_init_$Create$_0('Index: ' + index);
  return EmptyIterator_instance;
};
var EmptyList_instance;
function EmptyList_getInstance() {
  if (EmptyList_instance == null)
    new EmptyList();
  return EmptyList_instance;
}
function EmptyIterator() {
}
protoOf(EmptyIterator).h = function () {
  return false;
};
protoOf(EmptyIterator).g2 = function () {
  return false;
};
protoOf(EmptyIterator).i = function () {
  throw NoSuchElementException_init_$Create$();
};
protoOf(EmptyIterator).h2 = function () {
  throw NoSuchElementException_init_$Create$();
};
var EmptyIterator_instance;
function EmptyIterator_getInstance() {
  return EmptyIterator_instance;
}
function optimizeReadOnlyList(_this__u8e3s4) {
  switch (_this__u8e3s4.j()) {
    case 0:
      return emptyList();
    case 1:
      return listOf(_this__u8e3s4.o(0));
    default:
      return _this__u8e3s4;
  }
}
function throwCountOverflow() {
  throw ArithmeticException_init_$Create$_0('Count overflow has happened.');
}
function collectionSizeOrDefault(_this__u8e3s4, default_0) {
  var tmp;
  if (isInterface(_this__u8e3s4, Collection)) {
    tmp = _this__u8e3s4.j();
  } else {
    tmp = default_0;
  }
  return tmp;
}
function getOrImplicitDefault(_this__u8e3s4, key) {
  if (isInterface(_this__u8e3s4, MapWithDefault))
    return _this__u8e3s4.f6(key);
  var tmp$ret$0;
  $l$block_0: {
    // Inline function 'kotlin.collections.getOrElseIfMissing' call
    var value = _this__u8e3s4.d1(key);
    if (value == null && !_this__u8e3s4.c1(key)) {
      throw NoSuchElementException_init_$Create$_0('Key ' + toString_0(key) + ' is missing in the map.');
    } else {
      tmp$ret$0 = value;
      break $l$block_0;
    }
  }
  return tmp$ret$0;
}
function MapWithDefault() {
}
function mapOf(pairs) {
  return pairs.length > 0 ? toMap(pairs, LinkedHashMap_init_$Create$_0(mapCapacity(pairs.length))) : emptyMap();
}
function getValue(_this__u8e3s4, key) {
  return getOrImplicitDefault(_this__u8e3s4, key);
}
function toMap(_this__u8e3s4, destination) {
  // Inline function 'kotlin.apply' call
  putAll(destination, _this__u8e3s4);
  return destination;
}
function emptyMap() {
  var tmp = EmptyMap_getInstance();
  return isInterface(tmp, KtMap) ? tmp : THROW_CCE();
}
function putAll(_this__u8e3s4, pairs) {
  var inductionVariable = 0;
  var last = pairs.length;
  while (inductionVariable < last) {
    var _destruct__k2r9zo = pairs[inductionVariable];
    inductionVariable = inductionVariable + 1 | 0;
    var key = _destruct__k2r9zo.i6();
    var value = _destruct__k2r9zo.j6();
    _this__u8e3s4.p2(key, value);
  }
}
function EmptyMap() {
  EmptyMap_instance = this;
  this.k6_1 = new Long(-888910638, 1920087921);
}
protoOf(EmptyMap).equals = function (other) {
  var tmp;
  if (!(other == null) ? isInterface(other, KtMap) : false) {
    tmp = other.p();
  } else {
    tmp = false;
  }
  return tmp;
};
protoOf(EmptyMap).hashCode = function () {
  return 0;
};
protoOf(EmptyMap).toString = function () {
  return '{}';
};
protoOf(EmptyMap).j = function () {
  return 0;
};
protoOf(EmptyMap).p = function () {
  return true;
};
protoOf(EmptyMap).l6 = function (key) {
  return false;
};
protoOf(EmptyMap).c1 = function (key) {
  if (!true)
    return false;
  return this.l6(key);
};
protoOf(EmptyMap).m6 = function (key) {
  return null;
};
protoOf(EmptyMap).d1 = function (key) {
  if (!true)
    return null;
  return this.m6(key);
};
protoOf(EmptyMap).e1 = function () {
  return EmptySet_getInstance();
};
var EmptyMap_instance;
function EmptyMap_getInstance() {
  if (EmptyMap_instance == null)
    new EmptyMap();
  return EmptyMap_instance;
}
function addAll(_this__u8e3s4, elements) {
  if (isInterface(elements, Collection))
    return _this__u8e3s4.t1(elements);
  else {
    var result = false;
    var _iterator__ex2g4s = elements.g();
    while (_iterator__ex2g4s.h()) {
      var item = _iterator__ex2g4s.i();
      if (_this__u8e3s4.e(item))
        result = true;
    }
    return result;
  }
}
function convertToListIfNotCollection(_this__u8e3s4) {
  var tmp;
  if (isInterface(_this__u8e3s4, Collection)) {
    tmp = _this__u8e3s4;
  } else {
    tmp = toList(_this__u8e3s4);
  }
  return tmp;
}
function filterInPlace(_this__u8e3s4, predicate, predicateResultToRemove) {
  var result = false;
  // Inline function 'kotlin.with' call
  var $this$with = _this__u8e3s4.g();
  while ($this$with.h())
    if (predicate($this$with.i()) === predicateResultToRemove) {
      $this$with.y1();
      result = true;
    }
  return result;
}
function removeAll(_this__u8e3s4, predicate) {
  return filterInPlace(_this__u8e3s4, predicate, true);
}
function IntIterator() {
}
protoOf(IntIterator).i = function () {
  return this.n6();
};
function asReversed(_this__u8e3s4) {
  return new ReversedList(_this__u8e3s4);
}
function ReversedList$listIterator$1(this$0, $index) {
  this.p6_1 = this$0;
  this.o6_1 = this$0.r6_1.k(reversePositionIndex(this$0, $index));
}
protoOf(ReversedList$listIterator$1).h = function () {
  return this.o6_1.g2();
};
protoOf(ReversedList$listIterator$1).g2 = function () {
  return this.o6_1.h();
};
protoOf(ReversedList$listIterator$1).i = function () {
  return this.o6_1.h2();
};
protoOf(ReversedList$listIterator$1).h2 = function () {
  return this.o6_1.i();
};
protoOf(ReversedList$listIterator$1).y1 = function () {
  return this.o6_1.y1();
};
function ReversedList(delegate) {
  AbstractMutableList.call(this);
  this.r6_1 = delegate;
}
protoOf(ReversedList).j = function () {
  return this.r6_1.j();
};
protoOf(ReversedList).o = function (index) {
  return this.r6_1.o(reverseElementIndex(this, index));
};
protoOf(ReversedList).a2 = function (index) {
  return this.r6_1.a2(reverseElementIndex(this, index));
};
protoOf(ReversedList).s6 = function (index, element) {
  return this.r6_1.s1(reverseElementIndex(this, index), element);
};
protoOf(ReversedList).s1 = function (index, element) {
  return this.s6(index, element);
};
protoOf(ReversedList).t6 = function (index, element) {
  this.r6_1.i2(reversePositionIndex(this, index), element);
};
protoOf(ReversedList).i2 = function (index, element) {
  return this.t6(index, element);
};
protoOf(ReversedList).g = function () {
  return this.k(0);
};
protoOf(ReversedList).k = function (index) {
  return new ReversedList$listIterator$1(this, index);
};
function reverseElementIndex(_this__u8e3s4, index) {
  var tmp;
  if (0 <= index ? index <= get_lastIndex_1(_this__u8e3s4) : false) {
    tmp = get_lastIndex_1(_this__u8e3s4) - index | 0;
  } else {
    throw IndexOutOfBoundsException_init_$Create$_0('Element index ' + index + ' must be in range [' + numberRangeToNumber(0, get_lastIndex_1(_this__u8e3s4)).toString() + '].');
  }
  return tmp;
}
function reversePositionIndex(_this__u8e3s4, index) {
  var tmp;
  if (0 <= index ? index <= _this__u8e3s4.j() : false) {
    tmp = _this__u8e3s4.j() - index | 0;
  } else {
    throw IndexOutOfBoundsException_init_$Create$_0('Position index ' + index + ' must be in range [' + numberRangeToNumber(0, _this__u8e3s4.j()).toString() + '].');
  }
  return tmp;
}
function emptySet() {
  return EmptySet_getInstance();
}
function optimizeReadOnlySet(_this__u8e3s4) {
  switch (_this__u8e3s4.j()) {
    case 0:
      return emptySet();
    case 1:
      return setOf(_this__u8e3s4.g().i());
    default:
      return _this__u8e3s4;
  }
}
function EmptySet() {
  EmptySet_instance = this;
  this.u6_1 = new Long(1993859828, 793161749);
}
protoOf(EmptySet).equals = function (other) {
  var tmp;
  if (!(other == null) ? isInterface(other, KtSet) : false) {
    tmp = other.p();
  } else {
    tmp = false;
  }
  return tmp;
};
protoOf(EmptySet).hashCode = function () {
  return 0;
};
protoOf(EmptySet).toString = function () {
  return '[]';
};
protoOf(EmptySet).j = function () {
  return 0;
};
protoOf(EmptySet).p = function () {
  return true;
};
protoOf(EmptySet).d6 = function (element) {
  return false;
};
protoOf(EmptySet).w = function (element) {
  if (!false)
    return false;
  var tmp;
  if (false) {
    tmp = element;
  } else {
    tmp = THROW_CCE();
  }
  return this.d6(tmp);
};
protoOf(EmptySet).v6 = function (elements) {
  return elements.p();
};
protoOf(EmptySet).z = function (elements) {
  return this.v6(elements);
};
protoOf(EmptySet).g = function () {
  return EmptyIterator_instance;
};
var EmptySet_instance;
function EmptySet_getInstance() {
  if (EmptySet_instance == null)
    new EmptySet();
  return EmptySet_instance;
}
function hashSetOf(elements) {
  return toCollection(elements, HashSet_init_$Create$_0(mapCapacity(elements.length)));
}
function compareBy(selectors) {
  // Inline function 'kotlin.require' call
  // Inline function 'kotlin.require' call
  if (!(selectors.length > 0)) {
    var message = 'Failed requirement.';
    throw IllegalArgumentException_init_$Create$_0(toString_1(message));
  }
  var tmp = compareBy$lambda(selectors);
  return new sam$kotlin_Comparator$0_0(tmp);
}
function naturalOrder() {
  var tmp = NaturalOrderComparator_instance;
  return isInterface(tmp, Comparator) ? tmp : THROW_CCE();
}
function compareValues(a, b) {
  if (a == null)
    return b == null ? 0 : -1;
  if (b == null)
    return 1;
  return compareTo((!(a == null) ? isComparable(a) : false) ? a : THROW_CCE(), b);
}
function compareValuesByImpl(a, b, selectors) {
  var inductionVariable = 0;
  var last = selectors.length;
  while (inductionVariable < last) {
    var fn = selectors[inductionVariable];
    inductionVariable = inductionVariable + 1 | 0;
    var v1 = fn(a);
    var v2 = fn(b);
    var diff = compareValues(v1, v2);
    if (!(diff === 0))
      return diff;
  }
  return 0;
}
function NaturalOrderComparator() {
}
protoOf(NaturalOrderComparator).w6 = function (a, b) {
  return compareTo(a, b);
};
protoOf(NaturalOrderComparator).compare = function (a, b) {
  var tmp = (!(a == null) ? isComparable(a) : false) ? a : THROW_CCE();
  return this.w6(tmp, (!(b == null) ? isComparable(b) : false) ? b : THROW_CCE());
};
var NaturalOrderComparator_instance;
function NaturalOrderComparator_getInstance() {
  return NaturalOrderComparator_instance;
}
function sam$kotlin_Comparator$0_0(function_0) {
  this.x6_1 = function_0;
}
protoOf(sam$kotlin_Comparator$0_0).l5 = function (a, b) {
  return this.x6_1(a, b);
};
protoOf(sam$kotlin_Comparator$0_0).compare = function (a, b) {
  return this.l5(a, b);
};
protoOf(sam$kotlin_Comparator$0_0).p1 = function () {
  return this.x6_1;
};
protoOf(sam$kotlin_Comparator$0_0).equals = function (other) {
  var tmp;
  if (!(other == null) ? isInterface(other, Comparator) : false) {
    var tmp_0;
    if (!(other == null) ? isInterface(other, FunctionAdapter) : false) {
      tmp_0 = equals(this.p1(), other.p1());
    } else {
      tmp_0 = false;
    }
    tmp = tmp_0;
  } else {
    tmp = false;
  }
  return tmp;
};
protoOf(sam$kotlin_Comparator$0_0).hashCode = function () {
  return hashCode_0(this.p1());
};
function compareBy$lambda($selectors) {
  return function (a, b) {
    return compareValuesByImpl(a, b, $selectors);
  };
}
function EnumEntriesList(entries) {
  AbstractList.call(this);
  this.y6_1 = entries;
}
protoOf(EnumEntriesList).j = function () {
  return this.y6_1.length;
};
protoOf(EnumEntriesList).o = function (index) {
  Companion_instance_3.w2(index, this.y6_1.length);
  return this.y6_1[index];
};
protoOf(EnumEntriesList).z6 = function (element) {
  if (element === null)
    return false;
  var target = getOrNull(this.y6_1, element.g1_1);
  return target === element;
};
protoOf(EnumEntriesList).w = function (element) {
  if (!(element instanceof Enum))
    return false;
  return this.z6(element instanceof Enum ? element : THROW_CCE());
};
protoOf(EnumEntriesList).a7 = function (element) {
  if (element === null)
    return -1;
  var ordinal = element.g1_1;
  var target = getOrNull(this.y6_1, ordinal);
  return target === element ? ordinal : -1;
};
protoOf(EnumEntriesList).y = function (element) {
  if (!(element instanceof Enum))
    return -1;
  return this.a7(element instanceof Enum ? element : THROW_CCE());
};
function enumEntries(entries) {
  return new EnumEntriesList(entries);
}
function getProgressionLastElement(start, end, step) {
  var tmp;
  if (step > 0) {
    tmp = start >= end ? end : end - differenceModulo(end, start, step) | 0;
  } else if (step < 0) {
    tmp = start <= end ? end : end + differenceModulo(start, end, -step | 0) | 0;
  } else {
    throw IllegalArgumentException_init_$Create$_0('Step is zero.');
  }
  return tmp;
}
function differenceModulo(a, b, c) {
  return mod(mod(a, c) - mod(b, c) | 0, c);
}
function mod(a, b) {
  var mod = a % b | 0;
  return mod >= 0 ? mod : mod + b | 0;
}
function Companion_7() {
  Companion_instance_7 = this;
  this.q_1 = new IntRange(1, 0);
}
var Companion_instance_7;
function Companion_getInstance_7() {
  if (Companion_instance_7 == null)
    new Companion_7();
  return Companion_instance_7;
}
function IntRange(start, endInclusive) {
  Companion_getInstance_7();
  IntProgression.call(this, start, endInclusive, 1);
}
protoOf(IntRange).e7 = function () {
  return this.s_1;
};
protoOf(IntRange).f7 = function () {
  return this.t_1;
};
protoOf(IntRange).p = function () {
  return this.s_1 > this.t_1;
};
protoOf(IntRange).equals = function (other) {
  var tmp;
  if (other instanceof IntRange) {
    tmp = this.p() && other.p() || (this.s_1 === other.s_1 && this.t_1 === other.t_1);
  } else {
    tmp = false;
  }
  return tmp;
};
protoOf(IntRange).hashCode = function () {
  return this.p() ? -1 : imul_0(31, this.s_1) + this.t_1 | 0;
};
protoOf(IntRange).toString = function () {
  return '' + this.s_1 + '..' + this.t_1;
};
function IntProgressionIterator(first, last, step) {
  IntIterator.call(this);
  this.g7_1 = step;
  this.h7_1 = last;
  this.i7_1 = this.g7_1 > 0 ? first <= last : first >= last;
  this.j7_1 = this.i7_1 ? first : this.h7_1;
}
protoOf(IntProgressionIterator).h = function () {
  return this.i7_1;
};
protoOf(IntProgressionIterator).n6 = function () {
  var value = this.j7_1;
  if (value === this.h7_1) {
    if (!this.i7_1)
      throw NoSuchElementException_init_$Create$();
    this.i7_1 = false;
  } else {
    this.j7_1 = this.j7_1 + this.g7_1 | 0;
  }
  return value;
};
function Companion_8() {
}
protoOf(Companion_8).r = function (rangeStart, rangeEnd, step) {
  return new IntProgression(rangeStart, rangeEnd, step);
};
var Companion_instance_8;
function Companion_getInstance_8() {
  return Companion_instance_8;
}
function IntProgression(start, endInclusive, step) {
  if (step === 0)
    throw IllegalArgumentException_init_$Create$_0('Step must be non-zero.');
  if (step === -2147483648)
    throw IllegalArgumentException_init_$Create$_0('Step must be greater than Int.MIN_VALUE to avoid overflow on negation.');
  this.s_1 = start;
  this.t_1 = getProgressionLastElement(start, endInclusive, step);
  this.u_1 = step;
}
protoOf(IntProgression).g = function () {
  return new IntProgressionIterator(this.s_1, this.t_1, this.u_1);
};
protoOf(IntProgression).p = function () {
  return this.u_1 > 0 ? this.s_1 > this.t_1 : this.s_1 < this.t_1;
};
protoOf(IntProgression).equals = function (other) {
  var tmp;
  if (other instanceof IntProgression) {
    tmp = this.p() && other.p() || (this.s_1 === other.s_1 && this.t_1 === other.t_1 && this.u_1 === other.u_1);
  } else {
    tmp = false;
  }
  return tmp;
};
protoOf(IntProgression).hashCode = function () {
  return this.p() ? -1 : imul_0(31, imul_0(31, this.s_1) + this.t_1 | 0) + this.u_1 | 0;
};
protoOf(IntProgression).toString = function () {
  return this.u_1 > 0 ? '' + this.s_1 + '..' + this.t_1 + ' step ' + this.u_1 : '' + this.s_1 + ' downTo ' + this.t_1 + ' step ' + (-this.u_1 | 0);
};
function checkStepIsPositive(isPositive, step) {
  if (!isPositive)
    throw IllegalArgumentException_init_$Create$_0('Step must be positive, was: ' + toString_1(step) + '.');
}
function appendElement(_this__u8e3s4, element, transform) {
  if (!(transform == null))
    _this__u8e3s4.f(transform(element));
  else {
    if (element == null ? true : isCharSequence(element))
      _this__u8e3s4.f(element);
    else {
      if (element instanceof Char)
        _this__u8e3s4.a5(element.k7_1);
      else {
        _this__u8e3s4.f(toString_1(element));
      }
    }
  }
}
function equals_0(_this__u8e3s4, other, ignoreCase) {
  ignoreCase = ignoreCase === VOID ? false : ignoreCase;
  if (_this__u8e3s4 === other)
    return true;
  if (!ignoreCase)
    return false;
  var thisUpper = uppercaseChar(_this__u8e3s4);
  var otherUpper = uppercaseChar(other);
  var tmp;
  if (thisUpper === otherUpper) {
    tmp = true;
  } else {
    // Inline function 'kotlin.text.lowercaseChar' call
    // Inline function 'kotlin.text.lowercase' call
    // Inline function 'kotlin.js.asDynamic' call
    // Inline function 'kotlin.js.unsafeCast' call
    var tmp$ret$1 = toString(thisUpper).toLowerCase();
    var tmp_0 = charCodeAt(tmp$ret$1, 0);
    // Inline function 'kotlin.text.lowercaseChar' call
    // Inline function 'kotlin.text.lowercase' call
    // Inline function 'kotlin.js.asDynamic' call
    // Inline function 'kotlin.js.unsafeCast' call
    var tmp$ret$5 = toString(otherUpper).toLowerCase();
    tmp = tmp_0 === charCodeAt(tmp$ret$5, 0);
  }
  return tmp;
}
function substringAfterLast(_this__u8e3s4, delimiter, missingDelimiterValue) {
  missingDelimiterValue = missingDelimiterValue === VOID ? _this__u8e3s4 : missingDelimiterValue;
  var index = lastIndexOf(_this__u8e3s4, delimiter);
  return index === -1 ? missingDelimiterValue : substring(_this__u8e3s4, index + 1 | 0, _this__u8e3s4.length);
}
function trimEnd(_this__u8e3s4, chars) {
  // Inline function 'kotlin.text.trimEnd' call
  var tmp0 = isCharSequence(_this__u8e3s4) ? _this__u8e3s4 : THROW_CCE();
  var tmp$ret$1;
  $l$block: {
    // Inline function 'kotlin.text.trimEnd' call
    var inductionVariable = charSequenceLength(tmp0) - 1 | 0;
    if (0 <= inductionVariable)
      do {
        var index = inductionVariable;
        inductionVariable = inductionVariable + -1 | 0;
        var it = charSequenceGet(tmp0, index);
        if (!contains(chars, it)) {
          tmp$ret$1 = charSequenceSubSequence(tmp0, 0, index + 1 | 0);
          break $l$block;
        }
      }
       while (0 <= inductionVariable);
    tmp$ret$1 = '';
  }
  return toString_1(tmp$ret$1);
}
function split(_this__u8e3s4, delimiters, ignoreCase, limit) {
  ignoreCase = ignoreCase === VOID ? false : ignoreCase;
  limit = limit === VOID ? 0 : limit;
  if (delimiters.length === 1) {
    return split_0(_this__u8e3s4, toString(delimiters[0]), ignoreCase, limit);
  }
  // Inline function 'kotlin.collections.map' call
  var this_0 = asIterable(rangesDelimitedBy(_this__u8e3s4, delimiters, VOID, ignoreCase, limit));
  // Inline function 'kotlin.collections.mapTo' call
  var destination = ArrayList_init_$Create$_0(collectionSizeOrDefault(this_0, 10));
  var _iterator__ex2g4s = this_0.g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var tmp$ret$2 = substring_0(_this__u8e3s4, item);
    destination.e(tmp$ret$2);
  }
  return destination;
}
function contains_0(_this__u8e3s4, char, ignoreCase) {
  ignoreCase = ignoreCase === VOID ? false : ignoreCase;
  return indexOf_1(_this__u8e3s4, char, VOID, ignoreCase) >= 0;
}
function trim(_this__u8e3s4) {
  // Inline function 'kotlin.text.trim' call
  var startIndex = 0;
  var endIndex = charSequenceLength(_this__u8e3s4) - 1 | 0;
  var startFound = false;
  $l$loop: while (startIndex <= endIndex) {
    var index = !startFound ? startIndex : endIndex;
    var p0 = charSequenceGet(_this__u8e3s4, index);
    var match = isWhitespace(p0);
    if (!startFound) {
      if (!match)
        startFound = true;
      else
        startIndex = startIndex + 1 | 0;
    } else {
      if (!match)
        break $l$loop;
      else
        endIndex = endIndex - 1 | 0;
    }
  }
  return charSequenceSubSequence(_this__u8e3s4, startIndex, endIndex + 1 | 0);
}
function lastIndexOf(_this__u8e3s4, char, startIndex, ignoreCase) {
  startIndex = startIndex === VOID ? get_lastIndex_2(_this__u8e3s4) : startIndex;
  ignoreCase = ignoreCase === VOID ? false : ignoreCase;
  var tmp;
  var tmp_0;
  if (ignoreCase) {
    tmp_0 = true;
  } else {
    tmp_0 = !(typeof _this__u8e3s4 === 'string');
  }
  if (tmp_0) {
    // Inline function 'kotlin.charArrayOf' call
    var tmp$ret$0 = charArrayOf([char]);
    tmp = lastIndexOfAny(_this__u8e3s4, tmp$ret$0, startIndex, ignoreCase);
  } else {
    // Inline function 'kotlin.text.nativeLastIndexOf' call
    // Inline function 'kotlin.text.nativeLastIndexOf' call
    var str = toString(char);
    // Inline function 'kotlin.js.asDynamic' call
    tmp = _this__u8e3s4.lastIndexOf(str, startIndex);
  }
  return tmp;
}
function split_0(_this__u8e3s4, delimiter, ignoreCase, limit) {
  requireNonNegativeLimit(limit);
  var currentOffset = 0;
  var nextIndex = indexOf_2(_this__u8e3s4, delimiter, currentOffset, ignoreCase);
  if (nextIndex === -1 || limit === 1) {
    return listOf(toString_1(_this__u8e3s4));
  }
  var isLimited = limit > 0;
  var result = ArrayList_init_$Create$_0(isLimited ? coerceAtMost(limit, 10) : 10);
  $l$loop: do {
    var tmp2 = currentOffset;
    // Inline function 'kotlin.text.substring' call
    var endIndex = nextIndex;
    var tmp$ret$0 = toString_1(charSequenceSubSequence(_this__u8e3s4, tmp2, endIndex));
    result.e(tmp$ret$0);
    currentOffset = nextIndex + delimiter.length | 0;
    if (isLimited && result.j() === (limit - 1 | 0))
      break $l$loop;
    nextIndex = indexOf_2(_this__u8e3s4, delimiter, currentOffset, ignoreCase);
  }
   while (!(nextIndex === -1));
  var tmp2_0 = currentOffset;
  // Inline function 'kotlin.text.substring' call
  var endIndex_0 = charSequenceLength(_this__u8e3s4);
  var tmp$ret$1 = toString_1(charSequenceSubSequence(_this__u8e3s4, tmp2_0, endIndex_0));
  result.e(tmp$ret$1);
  return result;
}
function rangesDelimitedBy(_this__u8e3s4, delimiters, startIndex, ignoreCase, limit) {
  startIndex = startIndex === VOID ? 0 : startIndex;
  ignoreCase = ignoreCase === VOID ? false : ignoreCase;
  limit = limit === VOID ? 0 : limit;
  requireNonNegativeLimit(limit);
  return new DelimitedRangesSequence(_this__u8e3s4, startIndex, limit, rangesDelimitedBy$lambda(delimiters, ignoreCase));
}
function substring_0(_this__u8e3s4, range) {
  return toString_1(charSequenceSubSequence(_this__u8e3s4, range.e7(), range.f7() + 1 | 0));
}
function indexOf_1(_this__u8e3s4, char, startIndex, ignoreCase) {
  startIndex = startIndex === VOID ? 0 : startIndex;
  ignoreCase = ignoreCase === VOID ? false : ignoreCase;
  var tmp;
  var tmp_0;
  if (ignoreCase) {
    tmp_0 = true;
  } else {
    tmp_0 = !(typeof _this__u8e3s4 === 'string');
  }
  if (tmp_0) {
    // Inline function 'kotlin.charArrayOf' call
    var tmp$ret$0 = charArrayOf([char]);
    tmp = indexOfAny(_this__u8e3s4, tmp$ret$0, startIndex, ignoreCase);
  } else {
    // Inline function 'kotlin.text.nativeIndexOf' call
    // Inline function 'kotlin.text.nativeIndexOf' call
    var str = toString(char);
    // Inline function 'kotlin.js.asDynamic' call
    tmp = _this__u8e3s4.indexOf(str, startIndex);
  }
  return tmp;
}
function get_lastIndex_2(_this__u8e3s4) {
  return charSequenceLength(_this__u8e3s4) - 1 | 0;
}
function lastIndexOfAny(_this__u8e3s4, chars, startIndex, ignoreCase) {
  startIndex = startIndex === VOID ? get_lastIndex_2(_this__u8e3s4) : startIndex;
  ignoreCase = ignoreCase === VOID ? false : ignoreCase;
  var tmp;
  if (!ignoreCase && chars.length === 1) {
    tmp = typeof _this__u8e3s4 === 'string';
  } else {
    tmp = false;
  }
  if (tmp) {
    var char = single(chars);
    // Inline function 'kotlin.text.nativeLastIndexOf' call
    // Inline function 'kotlin.text.nativeLastIndexOf' call
    var str = toString(char);
    // Inline function 'kotlin.js.asDynamic' call
    return _this__u8e3s4.lastIndexOf(str, startIndex);
  }
  var inductionVariable = coerceAtMost(startIndex, get_lastIndex_2(_this__u8e3s4));
  if (0 <= inductionVariable)
    do {
      var index = inductionVariable;
      inductionVariable = inductionVariable + -1 | 0;
      var charAtIndex = charSequenceGet(_this__u8e3s4, index);
      var tmp$ret$3;
      $l$block: {
        // Inline function 'kotlin.collections.any' call
        var inductionVariable_0 = 0;
        var last = chars.length;
        while (inductionVariable_0 < last) {
          var element = chars[inductionVariable_0];
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          if (equals_0(element, charAtIndex, ignoreCase)) {
            tmp$ret$3 = true;
            break $l$block;
          }
        }
        tmp$ret$3 = false;
      }
      if (tmp$ret$3)
        return index;
    }
     while (0 <= inductionVariable);
  return -1;
}
function requireNonNegativeLimit(limit) {
  // Inline function 'kotlin.require' call
  if (!(limit >= 0)) {
    var message = 'Limit must be non-negative, but was ' + limit;
    throw IllegalArgumentException_init_$Create$_0(toString_1(message));
  }
  return Unit_instance;
}
function indexOf_2(_this__u8e3s4, string, startIndex, ignoreCase) {
  startIndex = startIndex === VOID ? 0 : startIndex;
  ignoreCase = ignoreCase === VOID ? false : ignoreCase;
  var tmp;
  var tmp_0;
  if (ignoreCase) {
    tmp_0 = true;
  } else {
    tmp_0 = !(typeof _this__u8e3s4 === 'string');
  }
  if (tmp_0) {
    tmp = indexOf_3(_this__u8e3s4, string, startIndex, charSequenceLength(_this__u8e3s4), ignoreCase);
  } else {
    // Inline function 'kotlin.text.nativeIndexOf' call
    // Inline function 'kotlin.js.asDynamic' call
    tmp = _this__u8e3s4.indexOf(string, startIndex);
  }
  return tmp;
}
function calcNext($this) {
  if ($this.n7_1 < 0) {
    $this.l7_1 = 0;
    $this.o7_1 = null;
  } else {
    var tmp;
    var tmp_0;
    if ($this.q7_1.t7_1 > 0) {
      $this.p7_1 = $this.p7_1 + 1 | 0;
      tmp_0 = $this.p7_1 >= $this.q7_1.t7_1;
    } else {
      tmp_0 = false;
    }
    if (tmp_0) {
      tmp = true;
    } else {
      tmp = $this.n7_1 > charSequenceLength($this.q7_1.r7_1);
    }
    if (tmp) {
      $this.o7_1 = numberRangeToNumber($this.m7_1, get_lastIndex_2($this.q7_1.r7_1));
      $this.n7_1 = -1;
    } else {
      var match = $this.q7_1.u7_1($this.q7_1.r7_1, $this.n7_1);
      if (match == null) {
        $this.o7_1 = numberRangeToNumber($this.m7_1, get_lastIndex_2($this.q7_1.r7_1));
        $this.n7_1 = -1;
      } else {
        var index = match.i6();
        var length = match.j6();
        $this.o7_1 = until($this.m7_1, index);
        $this.m7_1 = index + length | 0;
        $this.n7_1 = $this.m7_1 + (length === 0 ? 1 : 0) | 0;
      }
    }
    $this.l7_1 = 1;
  }
}
function DelimitedRangesSequence$iterator$1(this$0) {
  this.q7_1 = this$0;
  this.l7_1 = -1;
  this.m7_1 = coerceIn(this$0.s7_1, 0, charSequenceLength(this$0.r7_1));
  this.n7_1 = this.m7_1;
  this.o7_1 = null;
  this.p7_1 = 0;
}
protoOf(DelimitedRangesSequence$iterator$1).i = function () {
  if (this.l7_1 === -1) {
    calcNext(this);
  }
  if (this.l7_1 === 0)
    throw NoSuchElementException_init_$Create$();
  var tmp = this.o7_1;
  var result = tmp instanceof IntRange ? tmp : THROW_CCE();
  this.o7_1 = null;
  this.l7_1 = -1;
  return result;
};
protoOf(DelimitedRangesSequence$iterator$1).h = function () {
  if (this.l7_1 === -1) {
    calcNext(this);
  }
  return this.l7_1 === 1;
};
function DelimitedRangesSequence(input, startIndex, limit, getNextMatch) {
  this.r7_1 = input;
  this.s7_1 = startIndex;
  this.t7_1 = limit;
  this.u7_1 = getNextMatch;
}
protoOf(DelimitedRangesSequence).g = function () {
  return new DelimitedRangesSequence$iterator$1(this);
};
function indexOfAny(_this__u8e3s4, chars, startIndex, ignoreCase) {
  startIndex = startIndex === VOID ? 0 : startIndex;
  ignoreCase = ignoreCase === VOID ? false : ignoreCase;
  var tmp;
  if (!ignoreCase && chars.length === 1) {
    tmp = typeof _this__u8e3s4 === 'string';
  } else {
    tmp = false;
  }
  if (tmp) {
    var char = single(chars);
    // Inline function 'kotlin.text.nativeIndexOf' call
    // Inline function 'kotlin.text.nativeIndexOf' call
    var str = toString(char);
    // Inline function 'kotlin.js.asDynamic' call
    return _this__u8e3s4.indexOf(str, startIndex);
  }
  var inductionVariable = coerceAtLeast(startIndex, 0);
  var last = get_lastIndex_2(_this__u8e3s4);
  if (inductionVariable <= last)
    do {
      var index = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var charAtIndex = charSequenceGet(_this__u8e3s4, index);
      var tmp$ret$3;
      $l$block: {
        // Inline function 'kotlin.collections.any' call
        var inductionVariable_0 = 0;
        var last_0 = chars.length;
        while (inductionVariable_0 < last_0) {
          var element = chars[inductionVariable_0];
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          if (equals_0(element, charAtIndex, ignoreCase)) {
            tmp$ret$3 = true;
            break $l$block;
          }
        }
        tmp$ret$3 = false;
      }
      if (tmp$ret$3)
        return index;
    }
     while (!(index === last));
  return -1;
}
function regionMatchesImpl(_this__u8e3s4, thisOffset, other, otherOffset, length, ignoreCase) {
  if (otherOffset < 0 || thisOffset < 0 || thisOffset > (charSequenceLength(_this__u8e3s4) - length | 0) || otherOffset > (charSequenceLength(other) - length | 0)) {
    return false;
  }
  var inductionVariable = 0;
  if (inductionVariable < length)
    do {
      var index = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      if (!equals_0(charSequenceGet(_this__u8e3s4, thisOffset + index | 0), charSequenceGet(other, otherOffset + index | 0), ignoreCase))
        return false;
    }
     while (inductionVariable < length);
  return true;
}
function indexOf_3(_this__u8e3s4, other, startIndex, endIndex, ignoreCase, last) {
  last = last === VOID ? false : last;
  var indices = !last ? numberRangeToNumber(coerceAtLeast(startIndex, 0), coerceAtMost(endIndex, charSequenceLength(_this__u8e3s4))) : downTo(coerceAtMost(startIndex, get_lastIndex_2(_this__u8e3s4)), coerceAtLeast(endIndex, 0));
  var tmp;
  if (typeof _this__u8e3s4 === 'string') {
    tmp = typeof other === 'string';
  } else {
    tmp = false;
  }
  if (tmp) {
    var inductionVariable = indices.s_1;
    var last_0 = indices.t_1;
    var step = indices.u_1;
    if (step > 0 && inductionVariable <= last_0 || (step < 0 && last_0 <= inductionVariable))
      do {
        var index = inductionVariable;
        inductionVariable = inductionVariable + step | 0;
        if (regionMatches(other, 0, _this__u8e3s4, index, other.length, ignoreCase))
          return index;
      }
       while (!(index === last_0));
  } else {
    var inductionVariable_0 = indices.s_1;
    var last_1 = indices.t_1;
    var step_0 = indices.u_1;
    if (step_0 > 0 && inductionVariable_0 <= last_1 || (step_0 < 0 && last_1 <= inductionVariable_0))
      do {
        var index_0 = inductionVariable_0;
        inductionVariable_0 = inductionVariable_0 + step_0 | 0;
        if (regionMatchesImpl(other, 0, _this__u8e3s4, index_0, charSequenceLength(other), ignoreCase))
          return index_0;
      }
       while (!(index_0 === last_1));
  }
  return -1;
}
function rangesDelimitedBy$lambda($delimiters, $ignoreCase) {
  return function ($this$DelimitedRangesSequence, currentIndex) {
    // Inline function 'kotlin.let' call
    var it = indexOfAny($this$DelimitedRangesSequence, $delimiters, currentIndex, $ignoreCase);
    return it < 0 ? null : to(it, 1);
  };
}
function Pair(first, second) {
  this.g6_1 = first;
  this.h6_1 = second;
}
protoOf(Pair).toString = function () {
  return '(' + toString_0(this.g6_1) + ', ' + toString_0(this.h6_1) + ')';
};
protoOf(Pair).i6 = function () {
  return this.g6_1;
};
protoOf(Pair).j6 = function () {
  return this.h6_1;
};
protoOf(Pair).hashCode = function () {
  var result = this.g6_1 == null ? 0 : hashCode_0(this.g6_1);
  result = imul_0(result, 31) + (this.h6_1 == null ? 0 : hashCode_0(this.h6_1)) | 0;
  return result;
};
protoOf(Pair).equals = function (other) {
  if (this === other)
    return true;
  if (!(other instanceof Pair))
    return false;
  if (!equals(this.g6_1, other.g6_1))
    return false;
  if (!equals(this.h6_1, other.h6_1))
    return false;
  return true;
};
function to(_this__u8e3s4, that) {
  return new Pair(_this__u8e3s4, that);
}
function Triple(first, second, third) {
  this.v7_1 = first;
  this.w7_1 = second;
  this.x7_1 = third;
}
protoOf(Triple).toString = function () {
  return '(' + toString_0(this.v7_1) + ', ' + toString_0(this.w7_1) + ', ' + toString_0(this.x7_1) + ')';
};
protoOf(Triple).i6 = function () {
  return this.v7_1;
};
protoOf(Triple).j6 = function () {
  return this.w7_1;
};
protoOf(Triple).y7 = function () {
  return this.x7_1;
};
protoOf(Triple).hashCode = function () {
  var result = this.v7_1 == null ? 0 : hashCode_0(this.v7_1);
  result = imul_0(result, 31) + (this.w7_1 == null ? 0 : hashCode_0(this.w7_1)) | 0;
  result = imul_0(result, 31) + (this.x7_1 == null ? 0 : hashCode_0(this.x7_1)) | 0;
  return result;
};
protoOf(Triple).equals = function (other) {
  if (this === other)
    return true;
  if (!(other instanceof Triple))
    return false;
  if (!equals(this.v7_1, other.v7_1))
    return false;
  if (!equals(this.w7_1, other.w7_1))
    return false;
  if (!equals(this.x7_1, other.x7_1))
    return false;
  return true;
};
function _UInt___init__impl__l7qpdl(data) {
  return data;
}
function _UInt___get_data__impl__f0vqqw($this) {
  return $this;
}
function Companion_9() {
  Companion_instance_9 = this;
  this.z7_1 = new Area(0.0, 0.0, 0.0, 0.0);
}
var Companion_instance_9;
function Companion_getInstance_9() {
  if (Companion_instance_9 == null)
    new Companion_9();
  return Companion_instance_9;
}
function Area(x, y, width, height) {
  Companion_getInstance_9();
  this.a8_1 = x;
  this.b8_1 = y;
  this.c8_1 = width;
  this.d8_1 = height;
}
protoOf(Area).e8 = function () {
  return this.a8_1 + this.c8_1;
};
protoOf(Area).f8 = function () {
  return this.b8_1 + this.d8_1;
};
protoOf(Area).g8 = function () {
  return this.a8_1 + this.c8_1 / 2;
};
protoOf(Area).h8 = function () {
  return this.b8_1 + this.d8_1 / 2;
};
protoOf(Area).i8 = function (px, py) {
  return px >= this.a8_1 && px < this.e8() && py >= this.b8_1 && py < this.f8();
};
protoOf(Area).j8 = function (other, way) {
  return new Area(this.a8_1 + (other.a8_1 - this.a8_1) * way, this.b8_1 + (other.b8_1 - this.b8_1) * way, this.c8_1 + (other.c8_1 - this.c8_1) * way, this.d8_1 + (other.d8_1 - this.d8_1) * way);
};
protoOf(Area).toString = function () {
  return 'Area(x=' + this.a8_1 + ', y=' + this.b8_1 + ', width=' + this.c8_1 + ', height=' + this.d8_1 + ')';
};
protoOf(Area).hashCode = function () {
  var result = getNumberHashCode(this.a8_1);
  result = imul_0(result, 31) + getNumberHashCode(this.b8_1) | 0;
  result = imul_0(result, 31) + getNumberHashCode(this.c8_1) | 0;
  result = imul_0(result, 31) + getNumberHashCode(this.d8_1) | 0;
  return result;
};
protoOf(Area).equals = function (other) {
  if (this === other)
    return true;
  if (!(other instanceof Area))
    return false;
  if (!equals(this.a8_1, other.a8_1))
    return false;
  if (!equals(this.b8_1, other.b8_1))
    return false;
  if (!equals(this.c8_1, other.c8_1))
    return false;
  if (!equals(this.d8_1, other.d8_1))
    return false;
  return true;
};
function ScanTree$sortedChildren$lambda(it) {
  return negate(it.h6_1);
}
function ScanTree$sortedChildren$lambda_0(this$0) {
  return function (it) {
    return this$0.l8_1.o(it.g6_1);
  };
}
function ScanTree(rootPath, rootName) {
  rootName = rootName === VOID ? substringAfterLast(trimEnd(rootPath, charArrayOf([_Char___init__impl__6a9atx(47)])), _Char___init__impl__6a9atx(47)) : rootName;
  this.k8_1 = rootPath;
  this.l8_1 = ArrayList_init_$Create$();
  this.m8_1 = new Int32Array(64);
  this.n8_1 = new Int32Array(64);
  this.o8_1 = new Int32Array(64);
  this.p8_1 = new Int32Array(64);
  this.q8_1 = longArray(64);
  this.r8_1 = new Int32Array(64);
  this.s8_1 = new Int32Array(64);
  this.t8_1 = longArray(64);
  this.u8_1 = longArray(64);
  this.v8_1 = 0;
  this.w8(-1, rootName, new Long(0, 0), 1);
}
protoOf(ScanTree).x8 = function () {
  return this.l8_1.j();
};
protoOf(ScanTree).y8 = function (parent, name, size, flag, inode, changed) {
  var node = this.l8_1.j();
  if (node === this.m8_1.length) {
    var room = imul_0(node, 2);
    this.m8_1 = copyOf(this.m8_1, room);
    this.n8_1 = copyOf(this.n8_1, room);
    this.o8_1 = copyOf(this.o8_1, room);
    this.p8_1 = copyOf(this.p8_1, room);
    this.q8_1 = copyOf_0(this.q8_1, room);
    this.r8_1 = copyOf(this.r8_1, room);
    this.s8_1 = copyOf(this.s8_1, room);
    this.t8_1 = copyOf_0(this.t8_1, room);
    this.u8_1 = copyOf_0(this.u8_1, room);
  }
  this.l8_1.e(name);
  this.m8_1[node] = parent;
  this.n8_1[node] = -1;
  this.o8_1[node] = -1;
  this.p8_1[node] = -1;
  this.q8_1[node] = size;
  this.s8_1[node] = flag;
  this.t8_1[node] = inode;
  this.u8_1[node] = changed;
  if (parent >= 0) {
    if (this.o8_1[parent] < 0) {
      this.n8_1[parent] = node;
    } else {
      this.p8_1[this.o8_1[parent]] = node;
    }
    this.o8_1[parent] = node;
  }
  return node;
};
protoOf(ScanTree).w8 = function (parent, name, size, flag, inode, changed, $super) {
  flag = flag === VOID ? 0 : flag;
  inode = inode === VOID ? new Long(0, 0) : inode;
  changed = changed === VOID ? new Long(0, 0) : changed;
  return $super === VOID ? this.y8(parent, name, size, flag, inode, changed) : $super.y8.call(this, parent, name, size, flag, inode, changed);
};
protoOf(ScanTree).z8 = function () {
  var inductionVariable = this.x8() - 1 | 0;
  if (1 <= inductionVariable)
    do {
      var node = inductionVariable;
      inductionVariable = inductionVariable + -1 | 0;
      var _array__4zh2yp = this.q8_1;
      var _index_0__fvwizt = this.m8_1[node];
      _array__4zh2yp[_index_0__fvwizt] = add(_array__4zh2yp[_index_0__fvwizt], this.q8_1[node]);
      var _array__4zh2yp_0 = this.r8_1;
      var _index_0__fvwizt_0 = this.m8_1[node];
      _array__4zh2yp_0[_index_0__fvwizt_0] = _array__4zh2yp_0[_index_0__fvwizt_0] + (this.a9(node, 1) ? this.r8_1[node] : this.a9(node, 16) ? 0 : 1) | 0;
    }
     while (1 <= inductionVariable);
  return this;
};
protoOf(ScanTree).b9 = function (node) {
  return this.l8_1.o(node);
};
protoOf(ScanTree).c9 = function (node) {
  return this.m8_1[node];
};
protoOf(ScanTree).d9 = function (node) {
  return this.q8_1[node];
};
protoOf(ScanTree).e9 = function (node) {
  return this.r8_1[node];
};
protoOf(ScanTree).a9 = function (node, flag) {
  return !((this.s8_1[node] & flag) === 0);
};
protoOf(ScanTree).f9 = function (node) {
  var result = ArrayList_init_$Create$();
  var child = this.n8_1[node];
  while (child >= 0) {
    if (!this.a9(child, 8)) {
      result.e(child);
    }
    child = this.p8_1[child];
  }
  return result;
};
protoOf(ScanTree).g9 = function (node) {
  // Inline function 'kotlin.collections.map' call
  var this_0 = this.f9(node);
  // Inline function 'kotlin.collections.mapTo' call
  var destination = ArrayList_init_$Create$_0(collectionSizeOrDefault(this_0, 10));
  var _iterator__ex2g4s = this_0.g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var tmp$ret$2 = to(item, this.q8_1[item]);
    destination.e(tmp$ret$2);
  }
  var tmp = destination;
  var tmp_0 = ScanTree$sortedChildren$lambda;
  // Inline function 'kotlin.collections.map' call
  var this_1 = sortedWith(tmp, compareBy([tmp_0, ScanTree$sortedChildren$lambda_0(this)]));
  // Inline function 'kotlin.collections.mapTo' call
  var destination_0 = ArrayList_init_$Create$_0(collectionSizeOrDefault(this_1, 10));
  var _iterator__ex2g4s_0 = this_1.g();
  while (_iterator__ex2g4s_0.h()) {
    var item_0 = _iterator__ex2g4s_0.i();
    var tmp$ret$5 = item_0.g6_1;
    destination_0.e(tmp$ret$5);
  }
  return destination_0;
};
protoOf(ScanTree).h9 = function (node) {
  return this.a9(node, 1) && !this.a9(node, 2);
};
protoOf(ScanTree).i9 = function (node) {
  var result = ArrayList_init_$Create$();
  var at = node;
  while (at >= 0) {
    result.e(at);
    at = this.m8_1[at];
  }
  return asReversed(result);
};
protoOf(ScanTree).j9 = function (node) {
  var depth = 0;
  var at = this.m8_1[node];
  while (at >= 0) {
    depth = depth + 1 | 0;
    at = this.m8_1[at];
  }
  return depth;
};
protoOf(ScanTree).k9 = function (node) {
  var tmp0 = this.i9(node);
  var tmp$ret$0;
  $l$block_0: {
    // Inline function 'kotlin.collections.any' call
    var tmp;
    if (isInterface(tmp0, Collection)) {
      tmp = tmp0.p();
    } else {
      tmp = false;
    }
    if (tmp) {
      tmp$ret$0 = false;
      break $l$block_0;
    }
    var _iterator__ex2g4s = tmp0.g();
    while (_iterator__ex2g4s.h()) {
      var element = _iterator__ex2g4s.i();
      if (this.a9(element, 8)) {
        tmp$ret$0 = true;
        break $l$block_0;
      }
    }
    tmp$ret$0 = false;
  }
  return tmp$ret$0;
};
protoOf(ScanTree).l9 = function (node) {
  if (node === 0 || this.k9(node))
    return Unit_instance;
  this.s8_1[node] = this.s8_1[node] | 8;
  var gone = this.q8_1[node];
  var count = this.a9(node, 1) ? this.r8_1[node] : 1;
  var at = this.m8_1[node];
  while (at >= 0) {
    var _array__4zh2yp = this.q8_1;
    var _index_0__fvwizt = at;
    _array__4zh2yp[_index_0__fvwizt] = subtract(_array__4zh2yp[_index_0__fvwizt], gone);
    var _array__4zh2yp_0 = this.r8_1;
    var _index_0__fvwizt_0 = at;
    _array__4zh2yp_0[_index_0__fvwizt_0] = _array__4zh2yp_0[_index_0__fvwizt_0] - count | 0;
    at = this.m8_1[at];
  }
  this.v8_1 = this.v8_1 + 1 | 0;
};
function Ship(x, y, nose, size, arrival, leave, isBehind) {
  this.m9_1 = x;
  this.n9_1 = y;
  this.o9_1 = nose;
  this.p9_1 = size;
  this.q9_1 = arrival;
  this.r9_1 = leave;
  this.s9_1 = isBehind;
}
function fleet(_this__u8e3s4, target, time, picture) {
  var radius = target.da_1;
  var count = 28;
  var blast = 3.45;
  var goal = new Spot(target.ba_1, target.ca_1);
  var size = Pixel_instance.ia(radius * 0.42, _this__u8e3s4.ha_1 * 4.5, _this__u8e3s4.ha_1 * 9);
  // Inline function 'kotlin.collections.List' call
  // Inline function 'kotlin.collections.MutableList' call
  var list = ArrayList_init_$Create$_0(count);
  // Inline function 'kotlin.repeat' call
  var inductionVariable = 0;
  if (inductionVariable < count)
    do {
      var index = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var angle = index / count * 2 * 3.141592653589793 + (_this__u8e3s4.ja(target.y9_1, index) - 0.5) * 0.16;
      var far = (radius + size * 1.7) * (1 + (index % 3 | 0) * 0.3) + _this__u8e3s4.ha_1 * 3;
      // Inline function 'kotlin.math.cos' call
      var tmp$ret$5 = Math.cos(angle);
      var x = goal.ka_1 + tmp$ret$5 * far * 1.25;
      // Inline function 'kotlin.math.sin' call
      var tmp$ret$6 = Math.sin(angle);
      var y = goal.la_1 + tmp$ret$6 * far * 0.8;
      var tmp0 = goal.la_1 - y;
      // Inline function 'kotlin.math.atan2' call
      var x_0 = goal.ka_1 - x;
      var tmp = Math.atan2(tmp0, x_0);
      var tmp_0 = size * (0.8 + (index % 3 | 0) * 0.16 + ((index % 9 | 0) === 0 ? 0.45 : 0.0));
      var tmp_1 = 0.05 + _this__u8e3s4.ma(target.y9_1, index, 2) * 0.75;
      var tmp_2 = 4.15 + _this__u8e3s4.ma(target.y9_1, index, 3) * 0.45;
      // Inline function 'kotlin.math.sin' call
      var tmp$ret$8 = Math.sin(angle);
      var tmp$ret$4 = new Ship(x, y, tmp, tmp_0, tmp_1, tmp_2, tmp$ret$8 < -0.25);
      list.e(tmp$ret$4);
    }
     while (inductionVariable < count);
  var ships = list;
  var _iterator__ex2g4s = ships.g();
  while (_iterator__ex2g4s.h()) {
    var ship = _iterator__ex2g4s.i();
    if (ship.s9_1) {
      fleet$fly(_this__u8e3s4, time, ship);
    }
  }
  var heat = _this__u8e3s4.na(1.1, blast, time);
  if (time < blast) {
    var swell = 1 + 0.1 * _this__u8e3s4.na(3.0, blast, time);
    // Inline function 'kotlin.math.max' call
    var b = radius * 0.22;
    var cell = Math.max(2.0, b);
    var tmp_3 = heat * heat * _this__u8e3s4.ha_1 * 0.8;
    // Inline function 'kotlin.math.sin' call
    var x_1 = time * 80;
    var tmp6 = tmp_3 * Math.sin(x_1);
    $l$block: {
      // Inline function 'dev.macontrol.cosmos.CosmosStage.draw' call
      if (!(swell > 0.01) || !(swell > 0.01)) {
        break $l$block;
      }
      var middleX = target.ba_1 + tmp6;
      var middleY = target.ca_1 + 0.0;
      // Inline function 'kotlin.math.cos' call
      var cosine = Math.cos(0.0);
      // Inline function 'kotlin.math.sin' call
      var sine = Math.sin(0.0);
      var tmp_4;
      if (0.0 === 0.0) {
        tmp_4 = target.z9_1 / 2 * swell;
      } else {
        var tmp_5 = target.da_1 * 1.5;
        // Inline function 'kotlin.math.max' call
        tmp_4 = tmp_5 * Math.max(swell, swell);
      }
      var halfX = tmp_4;
      var halfY = 0.0 === 0.0 ? target.aa_1 / 2 * swell : halfX;
      var progression = _this__u8e3s4.pa(middleY - halfY, middleY + halfY, _this__u8e3s4.ga_1);
      var inductionVariable_0 = progression.s_1;
      var last = progression.t_1;
      if (inductionVariable_0 <= last)
        do {
          var row = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var progression_0 = _this__u8e3s4.pa(middleX - halfX, middleX + halfX, _this__u8e3s4.fa_1);
          var inductionVariable_1 = progression_0.s_1;
          var last_0 = progression_0.t_1;
          if (inductionVariable_1 <= last_0)
            $l$loop_0: do {
              var column = inductionVariable_1;
              inductionVariable_1 = inductionVariable_1 + 1 | 0;
              var dx = column + 0.5 - middleX;
              var dy = row + 0.5 - middleY;
              // Inline function 'kotlin.math.floor' call
              var x_2 = target.ba_1 + (dx * cosine + dy * sine) / swell;
              var tmp$ret$15 = Math.floor(x_2);
              var fromX = numberToInt(tmp$ret$15);
              // Inline function 'kotlin.math.floor' call
              var x_3 = target.ca_1 + (dy * cosine - dx * sine) / swell;
              var tmp$ret$16 = Math.floor(x_3);
              var fromY = numberToInt(tmp$ret$16);
              var tmp_6;
              var tmp_7;
              var progression_1 = target.v9_1;
              var containsLower = progression_1.s_1;
              if (!(fromX <= progression_1.t_1 ? containsLower <= fromX : false)) {
                tmp_7 = true;
              } else {
                var progression_2 = target.w9_1;
                var containsLower_0 = progression_2.s_1;
                tmp_7 = !(fromY <= progression_2.t_1 ? containsLower_0 <= fromY : false);
              }
              if (tmp_7) {
                tmp_6 = true;
              } else {
                tmp_6 = !(picture.wa_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0] === target.t9_1);
              }
              if (tmp_6)
                continue $l$loop_0;
              var color = picture.va_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0];
              var tmp_8;
              if (picture.xa_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0]) {
                tmp_8 = color;
              } else {
                var tmp_9 = _this__u8e3s4.ab(color, 12595220, heat * 0.45);
                var tmp_10;
                // Inline function 'kotlin.math.abs' call
                var x_4 = Pixel_instance.bb(fromX / cell, fromY / cell, target.y9_1) - 0.5;
                if (Math.abs(x_4) < heat * 0.09) {
                  tmp_10 = heat;
                } else {
                  tmp_10 = 0.0;
                }
                tmp_8 = _this__u8e3s4.ab(tmp_9, 16765040, tmp_10);
              }
              var color_0 = tmp_8;
              if (color_0 === -1)
                continue $l$loop_0;
              if (true) {
                var old = _this__u8e3s4.ea_1[imul_0(row, _this__u8e3s4.fa_1) + column | 0];
                var tmp0_0 = old & 16711680;
                // Inline function 'kotlin.math.max' call
                var b_0 = color_0 & 16711680;
                var tmp_11 = Math.max(tmp0_0, b_0);
                var tmp0_1 = old & 65280;
                // Inline function 'kotlin.math.max' call
                var b_1 = color_0 & 65280;
                var tmp_12 = tmp_11 | Math.max(tmp0_1, b_1);
                var tmp0_2 = old & 255;
                // Inline function 'kotlin.math.max' call
                var b_2 = color_0 & 255;
                color_0 = tmp_12 | Math.max(tmp0_2, b_2);
              }
              _this__u8e3s4.cb(column, row, color_0);
            }
             while (!(column === last_0));
        }
         while (!(row === last));
    }
    _this__u8e3s4.db(goal.ka_1, goal.la_1, radius * 1.7, 16738864, heat * heat * 0.6);
  } else {
    shatter(_this__u8e3s4, target, picture, time - blast);
    _this__u8e3s4.oa(goal.ka_1, goal.la_1, radius, time - blast, 16752712, target.y9_1);
  }
  if (time > 1 && time < blast) {
    var iterator = ships.g();
    var index_0 = 0;
    while (iterator.h()) {
      var index_1 = index_0;
      index_0 = index_0 + 1 | 0;
      var ship_0 = iterator.i();
      var beat = time * 2.6 + _this__u8e3s4.ma(target.y9_1, index_1, 4);
      var way = beat % 1.0 * 1.3;
      var shot = numberToInt(beat);
      var end = new Spot(goal.ka_1 + (_this__u8e3s4.ma(index_1, shot, 1) - 0.5) * radius * 1.3, goal.la_1 + (_this__u8e3s4.ma(index_1, shot, 2) - 0.5) * radius * 1.3);
      if (way < 1) {
        // Inline function 'kotlin.math.max' call
        var b_3 = way - 0.3;
        var tail = Math.max(0.0, b_3);
        var tmp_13 = fleet$at(ship_0, end, tail);
        var tmp_14 = fleet$at(ship_0, end, way);
        // Inline function 'kotlin.math.max' call
        var b_4 = _this__u8e3s4.ha_1 * 0.4;
        var tmp$ret$23 = Math.max(0.5, b_4);
        _this__u8e3s4.eb(tmp_13, tmp_14, tmp$ret$23, (index_1 % 4 | 0) === 0 ? 16734792 : 8257440);
      } else {
        _this__u8e3s4.db(end.ka_1, end.la_1, _this__u8e3s4.ha_1 * 5, 16760944, (1.3 - way) * 3);
      }
    }
  }
  var _iterator__ex2g4s_0 = ships.g();
  while (_iterator__ex2g4s_0.h()) {
    var ship_1 = _iterator__ex2g4s_0.i();
    if (!ship_1.s9_1) {
      fleet$fly(_this__u8e3s4, time, ship_1);
    }
  }
}
function wedge(_this__u8e3s4, x, y, nose, size) {
  // Inline function 'kotlin.math.cos' call
  var cosine = Math.cos(nose);
  // Inline function 'kotlin.math.sin' call
  var sine = Math.sin(nose);
  var flip = cosine < 0 ? -1.0 : 1.0;
  // Inline function 'kotlin.doubleArrayOf' call
  var indexedObject = new Float64Array([-0.28, 0.0, 0.28]);
  var inductionVariable = 0;
  var last = indexedObject.length;
  while (inductionVariable < last) {
    var engine = indexedObject[inductionVariable];
    inductionVariable = inductionVariable + 1 | 0;
    // Inline function 'kotlin.let' call
    var it = wedge$at(x, cosine, flip, sine, size, y, -0.78, engine);
    _this__u8e3s4.db(it.ka_1, it.la_1, size * 0.45, 7321855, 1.0);
  }
  _this__u8e3s4.fb(listOf_0([wedge$at(x, cosine, flip, sine, size, y, 1.15, -0.05), wedge$at(x, cosine, flip, sine, size, y, -0.75, -0.52), wedge$at(x, cosine, flip, sine, size, y, -0.62, 0.0), wedge$at(x, cosine, flip, sine, size, y, 0.95, 0.0)]), 13883874);
  _this__u8e3s4.fb(listOf_0([wedge$at(x, cosine, flip, sine, size, y, 1.15, 0.05), wedge$at(x, cosine, flip, sine, size, y, 0.95, 0.0), wedge$at(x, cosine, flip, sine, size, y, -0.62, 0.0), wedge$at(x, cosine, flip, sine, size, y, -0.75, 0.52)]), 8029332);
  if (size <= 3)
    return Unit_instance;
  _this__u8e3s4.fb(listOf_0([wedge$at(x, cosine, flip, sine, size, y, 0.1, 0.0), wedge$at(x, cosine, flip, sine, size, y, -0.5, -0.16), wedge$at(x, cosine, flip, sine, size, y, -0.55, 0.14)]), 5134182);
  _this__u8e3s4.fb(listOf_0([wedge$at(x, cosine, flip, sine, size, y, -0.32, -0.08), wedge$at(x, cosine, flip, sine, size, y, -0.55, -0.42), wedge$at(x, cosine, flip, sine, size, y, -0.62, -0.08)]), 11187137);
  _this__u8e3s4.eb(wedge$at(x, cosine, flip, sine, size, y, 0.8, 0.0), wedge$at(x, cosine, flip, sine, size, y, -0.55, 0.0), 0.4, 3752270, 0.8);
}
function shatter(_this__u8e3s4, target, picture, time) {
  var share = time / 1.4;
  // Inline function 'kotlin.math.max' call
  var b = target.da_1 * 0.3;
  var cell = Math.max(2.0, b);
  if (share >= 1)
    return Unit_instance;
  var progression = target.w9_1;
  var inductionVariable = progression.s_1;
  var last = progression.t_1;
  if (inductionVariable <= last)
    do {
      var y = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var progression_0 = target.v9_1;
      var inductionVariable_0 = progression_0.s_1;
      var last_0 = progression_0.t_1;
      if (inductionVariable_0 <= last_0)
        $l$loop: do {
          var x = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var index = imul_0(y, _this__u8e3s4.fa_1) + x | 0;
          if (!(picture.wa_1[index] === target.t9_1) || picture.xa_1[index])
            continue $l$loop;
          var column = numberToInt(x / cell + Pixel_instance.gb(y / cell, 3.0, target.y9_1));
          var row = numberToInt(y / cell + Pixel_instance.gb(x / cell, 7.0, target.y9_1));
          var tmp = 1.5 + _this__u8e3s4.ma(column, row, target.y9_1) * 2.4;
          // Inline function 'kotlin.math.pow' call
          var this_0 = 1 - share;
          var grown = tmp * (1 - Math.pow(this_0, 2));
          var toX = Math_instance.hb(x + ((column + 0.5) * cell - target.ba_1) * grown);
          var toY = Math_instance.hb(y + ((row + 0.5) * cell - target.ca_1) * grown);
          _this__u8e3s4.ib(toX, toY, _this__u8e3s4.ab(picture.va_1[index], 16742960, 0.6 * (1 - share)), 1 - _this__u8e3s4.na(0.45, 1.0, share));
        }
         while (!(x === last_0));
    }
     while (!(y === last));
}
function machineMoon(_this__u8e3s4, target, time, picture) {
  var goal = new Spot(target.ba_1, target.ca_1);
  var side = goal.ka_1 < _this__u8e3s4.fa_1 / 2.0 ? 1.0 : -1.0;
  var size = _this__u8e3s4.ha_1 * 19;
  var blast = 3.45;
  var star = Pixel_instance.ia(target.da_1 * 0.6, _this__u8e3s4.ha_1 * 3, _this__u8e3s4.ha_1 * 16);
  var away = 1 - _this__u8e3s4.na(0.0, 1.35, time) + _this__u8e3s4.na(4.45, 5.15, time);
  var moon = new Spot(Pixel_instance.ia(goal.ka_1 + side * _this__u8e3s4.ha_1 * 62, size * 1.15, _this__u8e3s4.fa_1 - size * 1.15) + side * away * _this__u8e3s4.ha_1 * 110, Pixel_instance.ia(goal.la_1 - _this__u8e3s4.ha_1 * 20, size * 1.2, _this__u8e3s4.ga_1 - size * 1.2));
  if (time < blast) {
    var heat = _this__u8e3s4.na(2.75, blast, time);
    var tmp = 1 + heat * 0.35;
    // Inline function 'kotlin.math.sin' call
    var x = time * 40;
    var beat = tmp + Math.sin(x) * heat * 0.05;
    $l$block: {
      // Inline function 'dev.macontrol.cosmos.CosmosStage.draw' call
      if (!(beat > 0.01) || !(beat > 0.01)) {
        break $l$block;
      }
      var middleX = target.ba_1 + 0.0;
      var middleY = target.ca_1 + 0.0;
      // Inline function 'kotlin.math.cos' call
      var cosine = Math.cos(0.0);
      // Inline function 'kotlin.math.sin' call
      var sine = Math.sin(0.0);
      var tmp_0;
      if (0.0 === 0.0) {
        tmp_0 = target.z9_1 / 2 * beat;
      } else {
        var tmp_1 = target.da_1 * 1.5;
        // Inline function 'kotlin.math.max' call
        tmp_0 = tmp_1 * Math.max(beat, beat);
      }
      var halfX = tmp_0;
      var halfY = 0.0 === 0.0 ? target.aa_1 / 2 * beat : halfX;
      var progression = _this__u8e3s4.pa(middleY - halfY, middleY + halfY, _this__u8e3s4.ga_1);
      var inductionVariable = progression.s_1;
      var last = progression.t_1;
      if (inductionVariable <= last)
        do {
          var row = inductionVariable;
          inductionVariable = inductionVariable + 1 | 0;
          var progression_0 = _this__u8e3s4.pa(middleX - halfX, middleX + halfX, _this__u8e3s4.fa_1);
          var inductionVariable_0 = progression_0.s_1;
          var last_0 = progression_0.t_1;
          if (inductionVariable_0 <= last_0)
            $l$loop_0: do {
              var column = inductionVariable_0;
              inductionVariable_0 = inductionVariable_0 + 1 | 0;
              var dx = column + 0.5 - middleX;
              var dy = row + 0.5 - middleY;
              // Inline function 'kotlin.math.floor' call
              var x_0 = target.ba_1 + (dx * cosine + dy * sine) / beat;
              var tmp$ret$5 = Math.floor(x_0);
              var fromX = numberToInt(tmp$ret$5);
              // Inline function 'kotlin.math.floor' call
              var x_1 = target.ca_1 + (dy * cosine - dx * sine) / beat;
              var tmp$ret$6 = Math.floor(x_1);
              var fromY = numberToInt(tmp$ret$6);
              var tmp_2;
              var tmp_3;
              var progression_1 = target.v9_1;
              var containsLower = progression_1.s_1;
              if (!(fromX <= progression_1.t_1 ? containsLower <= fromX : false)) {
                tmp_3 = true;
              } else {
                var progression_2 = target.w9_1;
                var containsLower_0 = progression_2.s_1;
                tmp_3 = !(fromY <= progression_2.t_1 ? containsLower_0 <= fromY : false);
              }
              if (tmp_3) {
                tmp_2 = true;
              } else {
                tmp_2 = !(picture.wa_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0] === target.t9_1);
              }
              if (tmp_2)
                continue $l$loop_0;
              var color = picture.va_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0];
              var color_0 = picture.xa_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0] ? color : _this__u8e3s4.ab(color, 16777215, heat * 0.5);
              if (color_0 === -1)
                continue $l$loop_0;
              if (true) {
                var old = _this__u8e3s4.ea_1[imul_0(row, _this__u8e3s4.fa_1) + column | 0];
                var tmp0 = old & 16711680;
                // Inline function 'kotlin.math.max' call
                var b = color_0 & 16711680;
                var tmp_4 = Math.max(tmp0, b);
                var tmp0_0 = old & 65280;
                // Inline function 'kotlin.math.max' call
                var b_0 = color_0 & 65280;
                var tmp_5 = tmp_4 | Math.max(tmp0_0, b_0);
                var tmp0_1 = old & 255;
                // Inline function 'kotlin.math.max' call
                var b_1 = color_0 & 255;
                color_0 = tmp_5 | Math.max(tmp0_1, b_1);
              }
              _this__u8e3s4.cb(column, row, color_0);
            }
             while (!(column === last_0));
        }
         while (!(row === last));
    }
    _this__u8e3s4.db(goal.ka_1, goal.la_1, star * (1.5 + heat * 2), 16770736, heat);
  } else {
    _this__u8e3s4.oa(goal.ka_1, goal.la_1, star, time - blast, 16760906, target.y9_1);
    var ray = 1 - _this__u8e3s4.na(0.05, 0.9, time - blast);
    var _iterator__ex2g4s = listOf_0([to(1, 0), to(-1, 0), to(0, 1), to(0, -1)]).g();
    while (_iterator__ex2g4s.h()) {
      var _destruct__k2r9zo = _iterator__ex2g4s.i();
      var dx_0 = _destruct__k2r9zo.i6();
      var dy_0 = _destruct__k2r9zo.j6();
      _this__u8e3s4.jb(goal, new Spot(goal.ka_1 + dx_0 * star * 9, goal.la_1 + dy_0 * star * 9), _this__u8e3s4.ha_1 * 0.9, 16774360, ray, 0.5);
    }
  }
  if (away >= 1)
    return Unit_instance;
  var tmp0_2 = goal.ka_1 - moon.ka_1;
  // Inline function 'kotlin.math.hypot' call
  var y = goal.la_1 - moon.la_1;
  var toSun = hypot(tmp0_2, y);
  var ux = (goal.ka_1 - moon.ka_1) / toSun;
  var uy = (goal.la_1 - moon.la_1) / toSun;
  var eye = new Spot(moon.ka_1 + ux * size * 0.5, moon.la_1 + uy * size * 0.5 - size * 0.16);
  var focus = new Spot(moon.ka_1 + ux * size * 1.3, moon.la_1 + uy * size * 1.3);
  moonBody(_this__u8e3s4, moon, size, eye, _this__u8e3s4.na(1.4, 2.7, time) * (1 - _this__u8e3s4.na(blast, blast + 0.5, time)));
  var charge = _this__u8e3s4.na(1.45, 2.65, time) * (1 - _this__u8e3s4.na(blast, blast + 0.45, time));
  if (charge <= 0)
    return Unit_instance;
  var inductionVariable_1 = 0;
  if (inductionVariable_1 < 6)
    do {
      var ray_0 = inductionVariable_1;
      inductionVariable_1 = inductionVariable_1 + 1 | 0;
      var angle = ray_0 * 3.141592653589793 / 3 + 0.3;
      // Inline function 'kotlin.math.cos' call
      var tmp$ret$12 = Math.cos(angle);
      var tmp_6 = eye.ka_1 + tmp$ret$12 * size * 0.27;
      // Inline function 'kotlin.math.sin' call
      var tmp$ret$13 = Math.sin(angle);
      var from = new Spot(tmp_6, eye.la_1 + tmp$ret$13 * size * 0.27);
      // Inline function 'kotlin.math.min' call
      var b_2 = charge * 1.6;
      var way = Math.min(1.0, b_2);
      var tmp_7 = new Spot(from.ka_1 + (focus.ka_1 - from.ka_1) * way, from.la_1 + (focus.la_1 - from.la_1) * way);
      // Inline function 'kotlin.math.max' call
      var b_3 = _this__u8e3s4.ha_1 * 0.55;
      var tmp$ret$15 = Math.max(0.5, b_3);
      _this__u8e3s4.eb(from, tmp_7, tmp$ret$15, 10481856, charge);
    }
     while (inductionVariable_1 < 6);
  _this__u8e3s4.db(focus.ka_1, focus.la_1, _this__u8e3s4.ha_1 * 12 * charge, 9109432, charge);
  _this__u8e3s4.kb(focus.ka_1, focus.la_1, _this__u8e3s4.ha_1 * 2.4 * charge, 15925238);
  var fire = _this__u8e3s4.na(2.65, 2.95, time);
  if (fire > 0) {
    var head = new Spot(focus.ka_1 + (goal.ka_1 - focus.ka_1) * fire, focus.la_1 + (goal.la_1 - focus.la_1) * fire);
    var thick = _this__u8e3s4.ha_1 * 2 * charge;
    _this__u8e3s4.eb(focus, head, thick * 2, 5892240, 0.4);
    _this__u8e3s4.eb(focus, head, thick, 11075528, 0.95);
    _this__u8e3s4.eb(focus, head, thick * 0.4, 16777215);
  }
}
function moonBody(_this__u8e3s4, moon, size, eye, charge) {
  var progression = _this__u8e3s4.pa(moon.la_1 - size, moon.la_1 + size, _this__u8e3s4.ga_1);
  var inductionVariable = progression.s_1;
  var last = progression.t_1;
  if (inductionVariable <= last)
    do {
      var row = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var progression_0 = _this__u8e3s4.pa(moon.ka_1 - size, moon.ka_1 + size, _this__u8e3s4.fa_1);
      var inductionVariable_0 = progression_0.s_1;
      var last_0 = progression_0.t_1;
      if (inductionVariable_0 <= last_0)
        $l$loop: do {
          var column = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var x = (column + 0.5 - moon.ka_1) / size;
          var y = (row + 0.5 - moon.la_1) / size;
          var square = x * x + y * y;
          if (square >= 1)
            continue $l$loop;
          // Inline function 'kotlin.math.sqrt' call
          var x_0 = 1 - square;
          var z = Math.sqrt(x_0);
          // Inline function 'kotlin.math.atan2' call
          var along = Math.atan2(x, z) * 5.5;
          // Inline function 'kotlin.math.asin' call
          var up = Math.asin(y) * 7;
          // Inline function 'kotlin.math.floor' call
          var tmp$ret$3 = Math.floor(along);
          var tmp = numberToInt(tmp$ret$3);
          // Inline function 'kotlin.math.floor' call
          var tmp$ret$4 = Math.floor(up);
          var plate = _this__u8e3s4.ma(tmp, numberToInt(tmp$ret$4), 77);
          var color = _this__u8e3s4.ab(9410467, 6976127, plate);
          // Inline function 'kotlin.math.floor' call
          var tmp0 = along - Math.floor(along);
          // Inline function 'kotlin.math.floor' call
          // Inline function 'kotlin.math.min' call
          var b = up - Math.floor(up);
          var seam = Math.min(tmp0, b);
          if (seam < 0.09)
            color = _this__u8e3s4.ab(color, 3883597, 0.7);
          // Inline function 'kotlin.math.abs' call
          var x_1 = y - 0.08;
          if (Math.abs(x_1) < 0.045)
            color = _this__u8e3s4.ma(column, row, 3) < 0.2 ? 16769696 : 2764858;
          if (plate < 0.3 && _this__u8e3s4.ma(column, row, 5) < 0.05)
            color = 16771512;
          if (y > 0.42 && (moon.ka_1 < eye.ka_1 ? -x : x) > 0.1 && seam > 0.24)
            color = 1316895;
          var light = Pixel_instance.ia(0.25 + (-x * 0.35 - y * 0.55 + z * 0.65), 0.12, 1.05);
          var tmp_0 = color;
          // Inline function 'kotlin.math.min' call
          var tmp$ret$9 = Math.min(1.0, light);
          _this__u8e3s4.cb(column, row, _this__u8e3s4.ab(329484, tmp_0, tmp$ret$9));
        }
         while (!(column === last_0));
    }
     while (!(row === last));
  var radius = size * 0.29;
  _this__u8e3s4.fb(moonBody$hexagon(eye, radius * 1.12), 3883597);
  _this__u8e3s4.fb(moonBody$hexagon(eye, radius), 5857646);
  _this__u8e3s4.fb(moonBody$hexagon(eye, radius * 0.62), 2830651);
  _this__u8e3s4.fb(moonBody$hexagon(eye, radius * 0.25), _this__u8e3s4.ab(1119515, 12124116, charge));
  var _iterator__ex2g4s = moonBody$hexagon(eye, radius * 0.98).g();
  while (_iterator__ex2g4s.h()) {
    var blade = _iterator__ex2g4s.i();
    _this__u8e3s4.eb(blade, eye, 0.4, 2830651);
  }
  _this__u8e3s4.db(eye.ka_1, eye.la_1, radius * 1.5, 9109432, charge * 0.7);
}
function visitor(_this__u8e3s4, target, time, picture) {
  var goal = new Spot(target.ba_1, target.ca_1);
  var arrive = _this__u8e3s4.na(0.5, 1.7, time);
  var leave = _this__u8e3s4.na(4.5, 5.5, time);
  var taken = _this__u8e3s4.na(2.6, 4.05, time);
  _this__u8e3s4.lb(197642, 0.55 * _this__u8e3s4.na(0.0, 0.7, time) * (1 - _this__u8e3s4.na(4.7, 5.6, time)));
  var light = _this__u8e3s4.na(0.1, 1.2, time) * (1 - _this__u8e3s4.na(4.05, 4.5, time));
  var far = _this__u8e3s4.ha_1 * 58;
  _this__u8e3s4.db(goal.ka_1, goal.la_1, far, 16763000, 0.95 * light);
  _this__u8e3s4.db(goal.ka_1, goal.la_1, far * 0.5, 16773324, 0.9 * light);
  var inductionVariable = 0;
  if (inductionVariable < 14)
    do {
      var ray = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var angle = ray / 14.0 * 2 * 3.141592653589793 + time * 0.12;
      // Inline function 'kotlin.math.sin' call
      var x = time * 1.3 + imul_0(ray, 2);
      var reach = far * (0.75 + 0.35 * Math.sin(x));
      // Inline function 'kotlin.math.cos' call
      var x_0 = angle - 0.05;
      var tmp$ret$1 = Math.cos(x_0);
      var tmp = goal.ka_1 + tmp$ret$1 * reach;
      // Inline function 'kotlin.math.sin' call
      var x_1 = angle - 0.05;
      var tmp$ret$2 = Math.sin(x_1);
      var tmp_0 = new Spot(tmp, goal.la_1 + tmp$ret$2 * reach);
      // Inline function 'kotlin.math.cos' call
      var x_2 = angle + 0.05;
      var tmp$ret$3 = Math.cos(x_2);
      var tmp_1 = goal.ka_1 + tmp$ret$3 * reach;
      // Inline function 'kotlin.math.sin' call
      var x_3 = angle + 0.05;
      var tmp$ret$4 = Math.sin(x_3);
      _this__u8e3s4.mb(listOf_0([goal, tmp_0, new Spot(tmp_1, goal.la_1 + tmp$ret$4 * reach)]), 16768160, 0.13 * light);
    }
     while (inductionVariable < 14);
  if (arrive > 0 && leave < 1) {
    var shape = visitorShape(goal, _this__u8e3s4.na(0.9, 2.1, time), _this__u8e3s4.na(1.7, 2.6, time) * (1 - leave * 0.6), time, _this__u8e3s4.ha_1 * 0.72 * (1 - leave * 0.65), (1 - arrive) * _this__u8e3s4.ha_1 * 26 - leave * _this__u8e3s4.ha_1 * 34);
    var share = arrive * (1 - leave);
    var _iterator__ex2g4s = shape.g();
    while (_iterator__ex2g4s.h()) {
      var part = _iterator__ex2g4s.i();
      // Inline function 'kotlin.math.max' call
      var b = _this__u8e3s4.ha_1 * 0.55;
      var tmp$ret$5 = Math.max(1.0, b);
      draw(_this__u8e3s4, part, tmp$ret$5, _this__u8e3s4.ab(2760752, 16763520, light), share * 0.9);
    }
    var _iterator__ex2g4s_0 = shape.g();
    while (_iterator__ex2g4s_0.h()) {
      var part_0 = _iterator__ex2g4s_0.i();
      draw(_this__u8e3s4, part_0, 0.0, 460301, share);
    }
    // Inline function 'kotlin.doubleArrayOf' call
    var indexedObject = new Float64Array([0.0, 2.1, 4.2]);
    var inductionVariable_0 = 0;
    var last = indexedObject.length;
    while (inductionVariable_0 < last) {
      var index = inductionVariable_0;
      var orbit = indexedObject[inductionVariable_0];
      inductionVariable_0 = inductionVariable_0 + 1 | 0;
      var angle_0 = orbit + time * 1.1;
      // Inline function 'kotlin.math.cos' call
      var tmp$ret$7 = Math.cos(angle_0);
      var x_4 = goal.ka_1 + tmp$ret$7 * _this__u8e3s4.ha_1 * 33;
      var tmp_2 = goal.la_1 - _this__u8e3s4.ha_1 * 6;
      // Inline function 'kotlin.math.sin' call
      var y = tmp_2 + Math.sin(angle_0) * _this__u8e3s4.ha_1 * 9;
      _this__u8e3s4.nb(x_4, y, _this__u8e3s4.ha_1 * (2 + index * 0.4), 460301, share);
      _this__u8e3s4.nb(x_4 - _this__u8e3s4.ha_1 * 0.5, y - _this__u8e3s4.ha_1 * 0.6, _this__u8e3s4.ha_1 * 0.7, 16768160, share * light);
    }
  }
  if (taken < 1) {
    var scale = 1 - taken * 0.97;
    var tmp12 = taken * taken * 9;
    $l$block: {
      // Inline function 'dev.macontrol.cosmos.CosmosStage.draw' call
      if (!(scale > 0.01) || !(scale > 0.01)) {
        break $l$block;
      }
      var middleX = target.ba_1 + 0.0;
      var middleY = target.ca_1 + 0.0;
      // Inline function 'kotlin.math.cos' call
      var cosine = Math.cos(tmp12);
      // Inline function 'kotlin.math.sin' call
      var sine = Math.sin(tmp12);
      var tmp_3;
      if (tmp12 === 0.0) {
        tmp_3 = target.z9_1 / 2 * scale;
      } else {
        var tmp_4 = target.da_1 * 1.5;
        // Inline function 'kotlin.math.max' call
        tmp_3 = tmp_4 * Math.max(scale, scale);
      }
      var halfX = tmp_3;
      var halfY = tmp12 === 0.0 ? target.aa_1 / 2 * scale : halfX;
      var progression = _this__u8e3s4.pa(middleY - halfY, middleY + halfY, _this__u8e3s4.ga_1);
      var inductionVariable_1 = progression.s_1;
      var last_0 = progression.t_1;
      if (inductionVariable_1 <= last_0)
        do {
          var row = inductionVariable_1;
          inductionVariable_1 = inductionVariable_1 + 1 | 0;
          var progression_0 = _this__u8e3s4.pa(middleX - halfX, middleX + halfX, _this__u8e3s4.fa_1);
          var inductionVariable_2 = progression_0.s_1;
          var last_1 = progression_0.t_1;
          if (inductionVariable_2 <= last_1)
            $l$loop_0: do {
              var column = inductionVariable_2;
              inductionVariable_2 = inductionVariable_2 + 1 | 0;
              var dx = column + 0.5 - middleX;
              var dy = row + 0.5 - middleY;
              // Inline function 'kotlin.math.floor' call
              var x_5 = target.ba_1 + (dx * cosine + dy * sine) / scale;
              var tmp$ret$13 = Math.floor(x_5);
              var fromX = numberToInt(tmp$ret$13);
              // Inline function 'kotlin.math.floor' call
              var x_6 = target.ca_1 + (dy * cosine - dx * sine) / scale;
              var tmp$ret$14 = Math.floor(x_6);
              var fromY = numberToInt(tmp$ret$14);
              var tmp_5;
              var tmp_6;
              var progression_1 = target.v9_1;
              var containsLower = progression_1.s_1;
              if (!(fromX <= progression_1.t_1 ? containsLower <= fromX : false)) {
                tmp_6 = true;
              } else {
                var progression_2 = target.w9_1;
                var containsLower_0 = progression_2.s_1;
                tmp_6 = !(fromY <= progression_2.t_1 ? containsLower_0 <= fromY : false);
              }
              if (tmp_6) {
                tmp_5 = true;
              } else {
                tmp_5 = !(picture.wa_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0] === target.t9_1);
              }
              if (tmp_5)
                continue $l$loop_0;
              var color = picture.va_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0];
              var color_0 = time > 0.5 && picture.xa_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0] ? -1 : color;
              if (color_0 === -1)
                continue $l$loop_0;
              if (true) {
                var old = _this__u8e3s4.ea_1[imul_0(row, _this__u8e3s4.fa_1) + column | 0];
                var tmp0 = old & 16711680;
                // Inline function 'kotlin.math.max' call
                var b_0 = color_0 & 16711680;
                var tmp_7 = Math.max(tmp0, b_0);
                var tmp0_0 = old & 65280;
                // Inline function 'kotlin.math.max' call
                var b_1 = color_0 & 65280;
                var tmp_8 = tmp_7 | Math.max(tmp0_0, b_1);
                var tmp0_1 = old & 255;
                // Inline function 'kotlin.math.max' call
                var b_2 = color_0 & 255;
                color_0 = tmp_8 | Math.max(tmp0_1, b_2);
              }
              _this__u8e3s4.cb(column, row, color_0);
            }
             while (!(column === last_1));
        }
         while (!(row === last_0));
    }
    if (taken > 0) {
      var inductionVariable_3 = 0;
      if (inductionVariable_3 < 18)
        do {
          var thread = inductionVariable_3;
          inductionVariable_3 = inductionVariable_3 + 1 | 0;
          var age = (time * 1.4 + _this__u8e3s4.ja(target.y9_1, thread)) % 1.0;
          var angle_1 = _this__u8e3s4.ma(target.y9_1, thread, 1) * 2 * 3.141592653589793 + age * 4;
          var reach_0 = target.da_1 * 1.2 * (1 - age);
          // Inline function 'kotlin.math.cos' call
          var tmp$ret$19 = Math.cos(angle_1);
          var tmp_9 = goal.ka_1 + tmp$ret$19 * reach_0;
          // Inline function 'kotlin.math.sin' call
          var tmp$ret$20 = Math.sin(angle_1);
          _this__u8e3s4.nb(tmp_9, goal.la_1 + tmp$ret$20 * reach_0, _this__u8e3s4.ha_1 * 0.5, 16771256, age * (1 - taken * 0.5));
        }
         while (inductionVariable_3 < 18);
    }
  }
  var snap = _this__u8e3s4.na(3.85, 4.05, time) * (1 - _this__u8e3s4.na(4.05, 4.7, time));
  _this__u8e3s4.db(goal.ka_1, goal.la_1, _this__u8e3s4.ha_1 * 16, 16777215, snap * 1.3);
  _this__u8e3s4.kb(goal.ka_1, goal.la_1, _this__u8e3s4.ha_1 * 1.6 * snap, 16777215);
}
function Part(points, from, to) {
  from = from === VOID ? 0.0 : from;
  to = to === VOID ? 0.0 : to;
  this.ob_1 = points;
  this.pb_1 = from;
  this.qb_1 = to;
}
function draw(_this__u8e3s4, part, rim, color, share) {
  var points = part.ob_1;
  if (points.j() === 2)
    return _this__u8e3s4.jb(points.o(0), points.o(1), part.pb_1 + rim, color, share, part.qb_1 + rim);
  _this__u8e3s4.mb(points, color, share);
  if (rim > 0) {
    var inductionVariable = 0;
    var last = points.j() - 1 | 0;
    if (inductionVariable <= last)
      do {
        var index = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        _this__u8e3s4.eb(points.o(index), points.o((index + 1 | 0) % points.j() | 0), rim, color, share);
      }
       while (inductionVariable <= last);
  }
}
function visitorShape(goal, open, reach, time, size, lift) {
  var parts = ArrayList_init_$Create$();
  // Inline function 'kotlin.math.sin' call
  var x = time * 2;
  var breath = Math.sin(x) * 0.6;
  // Inline function 'kotlin.doubleArrayOf' call
  var sides = new Float64Array([-1.0, 1.0]);
  var inductionVariable = 0;
  var last = sides.length;
  while (inductionVariable < last) {
    var side = sides[inductionVariable];
    inductionVariable = inductionVariable + 1 | 0;
    var inductionVariable_0 = 0;
    if (inductionVariable_0 < 4)
      do {
        var blade = inductionVariable_0;
        inductionVariable_0 = inductionVariable_0 + 1 | 0;
        var tmp = -1.35 + blade * 0.52 * open;
        // Inline function 'kotlin.math.sin' call
        var x_0 = time * 1.6 + blade;
        var angle = tmp + Math.sin(x_0) * 0.03;
        var long = (46 - imul_0(blade, 6) | 0) * (0.35 + 0.65 * open);
        var rootX = side * 3;
        var rootY = -13 + blade * 2.5;
        parts.e(new Part(listOf_0([visitorShape$at(goal, size, breath, lift, rootX, rootY), visitorShape$tip(rootX, side, angle, long, rootY, goal, size, breath, lift, -0.11, 0.55), visitorShape$tip(rootX, side, angle, long, rootY, goal, size, breath, lift, 0.02, 1.0), visitorShape$tip(rootX, side, angle, long, rootY, goal, size, breath, lift, 0.11, 0.6)])));
      }
       while (inductionVariable_0 < 4);
  }
  var last_0 = visitorShape$at(goal, size, breath, lift, 0.0, 8.0);
  var inductionVariable_1 = 1;
  if (inductionVariable_1 <= 16)
    do {
      var step = inductionVariable_1;
      inductionVariable_1 = inductionVariable_1 + 1 | 0;
      var way = step / 16.0;
      var tmp_0 = way * way * 5.2;
      // Inline function 'kotlin.math.sin' call
      var x_1 = time * 1.4;
      var curl = tmp_0 + Math.sin(x_1) * 0.12;
      // Inline function 'kotlin.math.sin' call
      var tmp_1 = Math.sin(curl) * (4 + way * 13);
      var tmp_2 = 8 + way * 30;
      // Inline function 'kotlin.math.cos' call
      var tmp$ret$5 = Math.cos(curl);
      var next = visitorShape$at(goal, size, breath, lift, tmp_1, tmp_2 - (1 - tmp$ret$5) * 5);
      visitorShape$limb(parts, size, last_0, next, 4.2 - way * 3.4, 4.2 - (way + 1.0 / 16) * 3.4);
      last_0 = next;
    }
     while (inductionVariable_1 <= 16);
  visitorShape$limb(parts, size, visitorShape$at(goal, size, breath, lift, 0.0, -15.0), visitorShape$at(goal, size, breath, lift, 0.0, 9.0), 5.2, 3.8);
  visitorShape$limb(parts, size, visitorShape$at(goal, size, breath, lift, 0.0, -14.0), visitorShape$at(goal, size, breath, lift, 0.0, -27.0), 2.3, 1.5);
  parts.e(new Part(listOf_0([visitorShape$at(goal, size, breath, lift, 0.0, -24.0), visitorShape$at(goal, size, breath, lift, -3.4, -30.0), visitorShape$at(goal, size, breath, lift, -2.2, -35.0), visitorShape$at(goal, size, breath, lift, 0.0, -37.5), visitorShape$at(goal, size, breath, lift, 2.2, -35.0), visitorShape$at(goal, size, breath, lift, 3.4, -30.0)])));
  var inductionVariable_2 = 0;
  var last_1 = sides.length;
  while (inductionVariable_2 < last_1) {
    var side_0 = sides[inductionVariable_2];
    inductionVariable_2 = inductionVariable_2 + 1 | 0;
    parts.e(new Part(listOf_0([visitorShape$at(goal, size, breath, lift, side_0 * 1.5, -34.0), visitorShape$at(goal, size, breath, lift, side_0 * 9, -45.0), visitorShape$at(goal, size, breath, lift, side_0 * 3.6, -31.0)])));
    visitorShape$limb(parts, size, visitorShape$at(goal, size, breath, lift, side_0 * 1.5, -25.0), visitorShape$at(goal, size, breath, lift, side_0 * 5, -19.0), 0.7, 0.3);
    var handX = side_0 * (24 - 15 * reach);
    var handY = 8 - 6 * reach;
    visitorShape$limb(parts, size, visitorShape$at(goal, size, breath, lift, side_0 * 4, -12.0), visitorShape$at(goal, size, breath, lift, side_0 * 19, -5.0), 1.5, 1.0);
    visitorShape$limb(parts, size, visitorShape$at(goal, size, breath, lift, side_0 * 19, -5.0), visitorShape$at(goal, size, breath, lift, handX, handY), 1.0, 0.7);
    var inductionVariable_3 = 0;
    if (inductionVariable_3 < 4)
      do {
        var finger = inductionVariable_3;
        inductionVariable_3 = inductionVariable_3 + 1 | 0;
        visitorShape$limb(parts, size, visitorShape$at(goal, size, breath, lift, handX, handY), visitorShape$at(goal, size, breath, lift, handX - side_0 * (4 + (finger % 2 | 0) | 0), handY - 4 + finger * 2.6), 0.55, 0.3);
      }
       while (inductionVariable_3 < 4);
    visitorShape$limb(parts, size, visitorShape$at(goal, size, breath, lift, side_0 * 4, -4.0), visitorShape$at(goal, size, breath, lift, side_0 * 13, 6.0), 1.1, 0.8);
    visitorShape$limb(parts, size, visitorShape$at(goal, size, breath, lift, side_0 * 13, 6.0), visitorShape$at(goal, size, breath, lift, side_0 * 9, 15.0), 0.8, 0.4);
  }
  return parts;
}
function Coat(seed) {
  this.rb_1 = numberToInt(Pixel_instance.zb(seed, 1) * 6);
  this.sb_1 = Pixel_instance.zb(seed, 2) < 0.5;
  var tmp = this;
  // Inline function 'kotlin.intArrayOf' call
  tmp.tb_1 = (new Int32Array([15241274, 2039590, 10197664, 9071176, 7305349, 15854820]))[this.rb_1];
  var tmp_0 = this;
  // Inline function 'kotlin.arrayOf' call
  // Inline function 'kotlin.js.unsafeCast' call
  // Inline function 'kotlin.js.asDynamic' call
  tmp_0.ub_1 = [12083228, null, 5592414, 3942940, null, null][this.rb_1];
  this.vb_1 = this.rb_1 === 3;
  this.wb_1 = this.rb_1 === 5;
  this.xb_1 = this.sb_1 ? 16249836 : this.tb_1;
  this.yb_1 = this.rb_1 === 1 && !this.sb_1 ? 4864576 : 15769764;
}
function cat(_this__u8e3s4, target, time, picture) {
  var goal = new Spot(target.ba_1, target.ca_1);
  var turn = _this__u8e3s4.ja(target.y9_1, 3) * 2 * 3.141592653589793;
  var bend = (_this__u8e3s4.ja(target.y9_1, 4) - 0.5) * 1.5;
  var tmp0 = _this__u8e3s4.fa_1;
  // Inline function 'kotlin.math.hypot' call
  var y = _this__u8e3s4.ga_1;
  var most = hypot(tmp0, y) * 2;
  var from = cat$edge(_this__u8e3s4, goal, most, turn + 3.141592653589793, _this__u8e3s4.ha_1 * 25);
  var to = cat$edge(_this__u8e3s4, goal, most, turn + bend, target.da_1 * 1.6 + _this__u8e3s4.ha_1 * 14);
  var tmp0_0 = to.ka_1 - goal.ka_1;
  // Inline function 'kotlin.math.hypot' call
  var y_0 = to.la_1 - goal.la_1;
  // Inline function 'kotlin.math.max' call
  var b = hypot(tmp0_0, y_0);
  var far = Math.max(1.0, b);
  var ux = (to.ka_1 - goal.ka_1) / far;
  var uy = (to.la_1 - goal.la_1) / far;
  var tmp;
  if (time > 0.6 && time < 1.2) {
    // Inline function 'kotlin.math.sin' call
    var x = (time - 0.6) / 0.6 * 2 * 3.141592653589793;
    // Inline function 'kotlin.math.abs' call
    var x_0 = Math.sin(x);
    tmp = Math.abs(x_0);
  } else {
    tmp = 0.0;
  }
  var taps = tmp;
  // Inline function 'kotlin.math.pow' call
  var this_0 = Pixel_instance.ia((time - 1.2) / 0.75, 0.0, 1.0);
  var push = Math.pow(this_0, 2);
  var back = _this__u8e3s4.na(1.98, 2.5, time);
  var gone = far * push + (time > 0.75 ? _this__u8e3s4.ha_1 * 2 * (1 - taps) : 0.0);
  if (push < 1) {
    var tmp6 = ux * gone;
    var tmp8 = uy * gone;
    var tmp_0 = push * 2.5;
    var tmp_1;
    if (time > 0.75) {
      // Inline function 'kotlin.math.sin' call
      var x_1 = time * 9;
      tmp_1 = 0.06 * Math.sin(x_1);
    } else {
      tmp_1 = 0.0;
    }
    var tmp12 = tmp_0 + tmp_1;
    $l$block: {
      // Inline function 'dev.macontrol.cosmos.CosmosStage.draw' call
      if (!(1.0 > 0.01) || !(1.0 > 0.01)) {
        break $l$block;
      }
      var middleX = target.ba_1 + tmp6;
      var middleY = target.ca_1 + tmp8;
      // Inline function 'kotlin.math.cos' call
      var cosine = Math.cos(tmp12);
      // Inline function 'kotlin.math.sin' call
      var sine = Math.sin(tmp12);
      var tmp_2;
      if (tmp12 === 0.0) {
        tmp_2 = target.z9_1 / 2 * 1.0;
      } else {
        var tmp_3 = target.da_1 * 1.5;
        // Inline function 'kotlin.math.max' call
        tmp_2 = tmp_3 * Math.max(1.0, 1.0);
      }
      var halfX = tmp_2;
      var halfY = tmp12 === 0.0 ? target.aa_1 / 2 * 1.0 : halfX;
      var progression = _this__u8e3s4.pa(middleY - halfY, middleY + halfY, _this__u8e3s4.ga_1);
      var inductionVariable = progression.s_1;
      var last = progression.t_1;
      if (inductionVariable <= last)
        do {
          var row = inductionVariable;
          inductionVariable = inductionVariable + 1 | 0;
          var progression_0 = _this__u8e3s4.pa(middleX - halfX, middleX + halfX, _this__u8e3s4.fa_1);
          var inductionVariable_0 = progression_0.s_1;
          var last_0 = progression_0.t_1;
          if (inductionVariable_0 <= last_0)
            $l$loop_0: do {
              var column = inductionVariable_0;
              inductionVariable_0 = inductionVariable_0 + 1 | 0;
              var dx = column + 0.5 - middleX;
              var dy = row + 0.5 - middleY;
              // Inline function 'kotlin.math.floor' call
              var x_2 = target.ba_1 + (dx * cosine + dy * sine) / 1.0;
              var tmp$ret$11 = Math.floor(x_2);
              var fromX = numberToInt(tmp$ret$11);
              // Inline function 'kotlin.math.floor' call
              var x_3 = target.ca_1 + (dy * cosine - dx * sine) / 1.0;
              var tmp$ret$12 = Math.floor(x_3);
              var fromY = numberToInt(tmp$ret$12);
              var tmp_4;
              var tmp_5;
              var progression_1 = target.v9_1;
              var containsLower = progression_1.s_1;
              if (!(fromX <= progression_1.t_1 ? containsLower <= fromX : false)) {
                tmp_5 = true;
              } else {
                var progression_2 = target.w9_1;
                var containsLower_0 = progression_2.s_1;
                tmp_5 = !(fromY <= progression_2.t_1 ? containsLower_0 <= fromY : false);
              }
              if (tmp_5) {
                tmp_4 = true;
              } else {
                tmp_4 = !(picture.wa_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0] === target.t9_1);
              }
              if (tmp_4)
                continue $l$loop_0;
              var color = picture.va_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0];
              if (color === -1)
                continue $l$loop_0;
              if (true) {
                var old = _this__u8e3s4.ea_1[imul_0(row, _this__u8e3s4.fa_1) + column | 0];
                var tmp0_1 = old & 16711680;
                // Inline function 'kotlin.math.max' call
                var b_0 = color & 16711680;
                var tmp_6 = Math.max(tmp0_1, b_0);
                var tmp0_2 = old & 65280;
                // Inline function 'kotlin.math.max' call
                var b_1 = color & 65280;
                var tmp_7 = tmp_6 | Math.max(tmp0_2, b_1);
                var tmp0_3 = old & 255;
                // Inline function 'kotlin.math.max' call
                var b_2 = color & 255;
                color = tmp_7 | Math.max(tmp0_3, b_2);
              }
              _this__u8e3s4.cb(column, row, color);
            }
             while (!(column === last_0));
        }
         while (!(row === last));
    }
  }
  var size = Pixel_instance.ia(target.da_1 * 0.5, _this__u8e3s4.ha_1 * 7, _this__u8e3s4.ha_1 * 13);
  var hold = target.da_1 * 0.55 + size * 0.4 + taps * _this__u8e3s4.ha_1 * 7;
  var touch = new Spot(goal.ka_1 + ux * gone - ux * hold, goal.la_1 + uy * gone - uy * hold);
  var inside = _this__u8e3s4.na(0.0, 0.6, time) * (1 - back);
  paw(_this__u8e3s4, from, new Spot(from.ka_1 + (touch.ka_1 - from.ka_1) * inside, from.la_1 + (touch.la_1 - from.la_1) * inside), size, new Coat(target.y9_1));
}
function paw(_this__u8e3s4, from, end, size, coat) {
  var tmp0 = end.ka_1 - from.ka_1;
  // Inline function 'kotlin.math.hypot' call
  var y = end.la_1 - from.la_1;
  var long = hypot(tmp0, y);
  if (long <= 1)
    return Unit_instance;
  var ux = (end.ka_1 - from.ka_1) / long;
  var uy = (end.la_1 - from.la_1) / long;
  var thick = size * 0.78;
  var dark = _this__u8e3s4.ab(coat.tb_1, 0, 0.45);
  // Inline function 'kotlin.math.max' call
  var b = size * 0.35;
  var tmp$ret$1 = Math.max(1.0, b);
  // Inline function 'kotlin.math.max' call
  var b_0 = numberToInt(long / tmp$ret$1);
  var pieces = Math.max(6, b_0);
  // Inline function 'kotlin.collections.List' call
  // Inline function 'kotlin.collections.MutableList' call
  var list = ArrayList_init_$Create$_0(4);
  // Inline function 'kotlin.repeat' call
  var inductionVariable = 0;
  if (inductionVariable < 4)
    do {
      var index = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var angle = (index - 1.5) * 0.52;
      // Inline function 'kotlin.math.cos' call
      var tmp = ux * Math.cos(angle);
      // Inline function 'kotlin.math.sin' call
      var tmp$ret$9 = Math.sin(angle);
      var tmp_0 = end.ka_1 + (tmp - uy * tmp$ret$9) * size * 0.95;
      // Inline function 'kotlin.math.cos' call
      var tmp_1 = uy * Math.cos(angle);
      // Inline function 'kotlin.math.sin' call
      var tmp$ret$11 = Math.sin(angle);
      var tmp$ret$7 = new Spot(tmp_0, end.la_1 + (tmp_1 + ux * tmp$ret$11) * size * 0.95);
      list.e(tmp$ret$7);
    }
     while (inductionVariable < 4);
  var toes = list;
  // Inline function 'kotlin.math.max' call
  var b_1 = size * 0.09;
  var rim = Math.max(1.0, b_1);
  var tmp_2;
  if (coat.sb_1) {
    // Inline function 'kotlin.math.max' call
    var b_2 = 1 - size * 2.1 / long;
    tmp_2 = Math.max(0.0, b_2);
  } else {
    tmp_2 = 2.0;
  }
  var sock = tmp_2;
  paw$arm(pieces, _this__u8e3s4, thick, size, from, ux, long, uy, rim, paw$lambda(dark));
  _this__u8e3s4.kb(end.ka_1, end.la_1, size + rim, dark);
  var _iterator__ex2g4s = toes.g();
  while (_iterator__ex2g4s.h()) {
    var toe = _iterator__ex2g4s.i();
    _this__u8e3s4.kb(toe.ka_1, toe.la_1, size * 0.4 + rim, dark);
  }
  paw$arm(pieces, _this__u8e3s4, thick, size, from, ux, long, uy, 0.0, paw$lambda_0(sock, coat));
  if (!(coat.ub_1 == null)) {
    var gap = size * (coat.vb_1 ? 0.62 : 0.95);
    var tmp0_0 = long - size * 1.1;
    // Inline function 'kotlin.math.min' call
    var b_3 = sock * long;
    var last = Math.min(tmp0_0, b_3);
    var inductionVariable_0 = 0;
    // Inline function 'kotlin.math.max' call
    var tmp$ret$15 = Math.max(0.0, last);
    var last_0 = numberToInt(tmp$ret$15 / gap);
    if (inductionVariable_0 < last_0)
      do {
        var ring = inductionVariable_0;
        inductionVariable_0 = inductionVariable_0 + 1 | 0;
        var way = ring * gap / long;
        var half = thick * (1.25 - way * 0.25);
        var tmp_3 = paw$at(size, from, ux, long, uy, way, -half);
        // Inline function 'kotlin.math.min' call
        var b_4 = way + size * 0.22 / long;
        var tmp$ret$16 = Math.min(1.0, b_4);
        _this__u8e3s4.eb(tmp_3, paw$at(size, from, ux, long, uy, tmp$ret$16, half * ((ring % 2 | 0) === 0 ? 0.35 : 0.75)), size * (coat.vb_1 ? 0.09 : 0.16), coat.ub_1);
      }
       while (inductionVariable_0 < last_0);
  }
  _this__u8e3s4.kb(end.ka_1, end.la_1, size, coat.xb_1);
  var _iterator__ex2g4s_0 = toes.g();
  while (_iterator__ex2g4s_0.h()) {
    var toe_0 = _iterator__ex2g4s_0.i();
    _this__u8e3s4.kb(toe_0.ka_1, toe_0.la_1, size * 0.4, coat.xb_1);
    _this__u8e3s4.kb(toe_0.ka_1 + ux * size * 0.08, toe_0.la_1 + uy * size * 0.08, size * 0.19, coat.yb_1);
  }
  paw$pad(_this__u8e3s4, end, ux, uy, size, coat, 0.02, 0.0, 0.33);
  paw$pad(_this__u8e3s4, end, ux, uy, size, coat, -0.2, 0.26, 0.24);
  paw$pad(_this__u8e3s4, end, ux, uy, size, coat, -0.2, -0.26, 0.24);
  if (coat.wb_1 || coat.sb_1) {
    _this__u8e3s4.nb(end.ka_1 - ux * size * 0.6 - uy * size * 0.5, end.la_1 - uy * size * 0.6 + ux * size * 0.5, size * 0.2, 16777215, 0.6);
  }
}
function fleet$fly$at($ship, backX, long, backY, way) {
  return new Spot($ship.m9_1 + backX * long * way, $ship.n9_1 + backY * long * way);
}
function fleet$fly($this_fleet, $time, ship) {
  // Inline function 'kotlin.math.cos' call
  var x = ship.o9_1;
  var backX = -Math.cos(x);
  // Inline function 'kotlin.math.sin' call
  var x_0 = ship.o9_1;
  var backY = -Math.sin(x_0);
  var long = $this_fleet.fa_1;
  if ($time < ship.q9_1) {
    var way = Pixel_instance.ia(($time - ship.q9_1 + 0.22) / 0.22, 0.0, 1.0);
    if (way > 0) {
      $this_fleet.eb(fleet$fly$at(ship, backX, long, backY, (1 - way) * 0.5), fleet$fly$at(ship, backX, long, backY, 1 - way), 0.6, 13624575, 0.8);
    }
  } else if ($time < ship.r9_1) {
    // Inline function 'kotlin.math.min' call
    var b = ($time - ship.q9_1) / 0.25;
    var settled = Math.min(1.0, b);
    var drift = (1 - settled) * (1 - settled) * $this_fleet.ha_1 * 6;
    $this_fleet.db(ship.m9_1, ship.n9_1, ship.p9_1 * 1.6, 12573951, 0.9 * (1 - settled));
    wedge($this_fleet, ship.m9_1 + backX * drift, ship.n9_1 + backY * drift, ship.o9_1, ship.p9_1);
  } else {
    var way_0 = ($time - ship.r9_1) / 0.25;
    if (way_0 < 1) {
      $this_fleet.eb(fleet$fly$at(ship, backX, long, backY, -way_0 * way_0), fleet$fly$at(ship, backX, long, backY, -way_0), 0.6, 13624575, 0.8 * (1 - way_0));
    }
  }
}
function fleet$at(ship, end, way) {
  return new Spot(ship.m9_1 + (end.ka_1 - ship.m9_1) * way, ship.n9_1 + (end.la_1 - ship.n9_1) * way);
}
function wedge$at($x, cosine, flip, sine, $size, $y, along, side) {
  return new Spot($x + (along * cosine - side * flip * sine) * $size, $y + (along * sine + side * flip * cosine) * $size);
}
function moonBody$hexagon($eye, radius) {
  // Inline function 'kotlin.collections.List' call
  // Inline function 'kotlin.collections.MutableList' call
  var list = ArrayList_init_$Create$_0(6);
  // Inline function 'kotlin.repeat' call
  var inductionVariable = 0;
  if (inductionVariable < 6)
    do {
      var index = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      // Inline function 'kotlin.math.cos' call
      var x = index * 3.141592653589793 / 3 + 0.3;
      var tmp$ret$5 = Math.cos(x);
      var tmp = $eye.ka_1 + tmp$ret$5 * radius;
      // Inline function 'kotlin.math.sin' call
      var x_0 = index * 3.141592653589793 / 3 + 0.3;
      var tmp$ret$6 = Math.sin(x_0);
      var tmp$ret$4 = new Spot(tmp, $eye.la_1 + tmp$ret$6 * radius);
      list.e(tmp$ret$4);
    }
     while (inductionVariable < 6);
  return list;
}
function visitorShape$at($goal, $size, breath, $lift, x, y) {
  return new Spot($goal.ka_1 + x * $size, $goal.la_1 + (y + breath) * $size + $lift);
}
function visitorShape$limb(parts, $size, a, b, from, to) {
  parts.e(new Part(listOf_0([a, b]), from * $size, to * $size));
}
function visitorShape$tip(rootX, side, angle, long, rootY, $goal, $size, breath, $lift, turn, share) {
  // Inline function 'kotlin.math.cos' call
  var x = angle + turn;
  var tmp = rootX + side * Math.cos(x) * long * share;
  // Inline function 'kotlin.math.sin' call
  var x_0 = angle + turn;
  var tmp$ret$1 = Math.sin(x_0);
  return visitorShape$at($goal, $size, breath, $lift, tmp, rootY + tmp$ret$1 * long * share);
}
function cat$edge($this_cat, goal, most, angle, more) {
  // Inline function 'kotlin.math.cos' call
  var dx = Math.cos(angle);
  // Inline function 'kotlin.math.sin' call
  var dy = Math.sin(angle);
  var x = dx > 0 ? ($this_cat.fa_1 - goal.ka_1) / dx : dx < 0 ? -goal.ka_1 / dx : Infinity;
  var y = dy > 0 ? ($this_cat.ga_1 - goal.la_1) / dy : dy < 0 ? -goal.la_1 / dy : Infinity;
  // Inline function 'kotlin.math.min' call
  // Inline function 'kotlin.math.min' call
  var a = Math.min(x, y);
  var reach = Math.min(a, most) + more;
  return new Spot(goal.ka_1 + dx * reach, goal.la_1 + dy * reach);
}
function paw$at($size, $from, ux, long, uy, way, side) {
  side = side === VOID ? 0.0 : side;
  // Inline function 'kotlin.math.sin' call
  var x = way * 3.141592653589793;
  var out = side + Math.sin(x) * $size * 0.7;
  return new Spot($from.ka_1 + ux * long * way - uy * out, $from.la_1 + uy * long * way + ux * out);
}
function paw$arm(pieces, $this_paw, thick, $size, $from, ux, long, uy, extra, color) {
  var inductionVariable = 0;
  if (inductionVariable < pieces)
    do {
      var piece = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var a = piece / pieces;
      var b = (piece + 1.0) / pieces;
      $this_paw.jb(paw$at($size, $from, ux, long, uy, a), paw$at($size, $from, ux, long, uy, b), thick * (1.25 - a * 0.25) + extra, color(a), 1.0, thick * (1.25 - b * 0.25) + extra);
    }
     while (inductionVariable < pieces);
}
function paw$lambda($dark) {
  return function (it) {
    return $dark;
  };
}
function paw$lambda_0($sock, $coat) {
  return function (it) {
    return it > $sock ? 16249836 : $coat.tb_1;
  };
}
function paw$pad($this_paw, $end, ux, uy, $size, $coat, along, side, radius) {
  return $this_paw.kb($end.ka_1 + (ux * along - uy * side) * $size, $end.la_1 + (uy * along + ux * side) * $size, radius * $size, $coat.yb_1);
}
function get_HITS() {
  _init_properties_CosmosActsOnEarth_kt__i6rwzy();
  return HITS;
}
var HITS;
function press(_this__u8e3s4, target, time, picture) {
  _init_properties_CosmosActsOnEarth_kt__i6rwzy();
  var top = target.w9_1.s_1;
  var floor = target.w9_1.t_1 + 1.0;
  var left = target.v9_1.s_1;
  var right = target.v9_1.t_1 + 1.0;
  // Inline function 'kotlin.math.max' call
  var b = _this__u8e3s4.ha_1 * 0.8;
  var thin = Math.max(1.0, b);
  var pressed = _this__u8e3s4.na(0.45, 1.05, time);
  var tmp = -_this__u8e3s4.ha_1 * 14;
  var tmp_0 = top + _this__u8e3s4.ha_1 * 14;
  // Inline function 'kotlin.math.min' call
  var b_0 = time / 0.38;
  // Inline function 'kotlin.math.pow' call
  var this_0 = Math.min(1.0, b_0);
  var plate = tmp + tmp_0 * Math.pow(this_0, 2);
  plate = plate + (floor - thin - top) * pressed;
  var shake = pressed > 0 && pressed < 1 ? (_this__u8e3s4.ja(numberToInt(time * 40), target.y9_1) - 0.5) * _this__u8e3s4.ha_1 : 0.0;
  var up = _this__u8e3s4.na(1.2, 1.65, time);
  if (time <= 1.05) {
    // Inline function 'kotlin.math.max' call
    var b_1 = plate;
    // Inline function 'kotlin.math.max' call
    var b_2 = floor - Math.max(top, b_1);
    var rest = Math.max(thin, b_2);
    var squash = rest / target.aa_1;
    var tmp8 = floor - rest / 2 - target.ca_1;
    var tmp10 = 1 + (1 - squash) * 0.14;
    $l$block: {
      // Inline function 'dev.macontrol.cosmos.CosmosStage.draw' call
      if (!(tmp10 > 0.01) || !(squash > 0.01)) {
        break $l$block;
      }
      var middleX = target.ba_1 + shake;
      var middleY = target.ca_1 + tmp8;
      // Inline function 'kotlin.math.cos' call
      var cosine = Math.cos(0.0);
      // Inline function 'kotlin.math.sin' call
      var sine = Math.sin(0.0);
      var tmp_1;
      if (0.0 === 0.0) {
        tmp_1 = target.z9_1 / 2 * tmp10;
      } else {
        var tmp_2 = target.da_1 * 1.5;
        // Inline function 'kotlin.math.max' call
        tmp_1 = tmp_2 * Math.max(tmp10, squash);
      }
      var halfX = tmp_1;
      var halfY = 0.0 === 0.0 ? target.aa_1 / 2 * squash : halfX;
      var progression = _this__u8e3s4.pa(middleY - halfY, middleY + halfY, _this__u8e3s4.ga_1);
      var inductionVariable = progression.s_1;
      var last = progression.t_1;
      if (inductionVariable <= last)
        do {
          var row = inductionVariable;
          inductionVariable = inductionVariable + 1 | 0;
          var progression_0 = _this__u8e3s4.pa(middleX - halfX, middleX + halfX, _this__u8e3s4.fa_1);
          var inductionVariable_0 = progression_0.s_1;
          var last_0 = progression_0.t_1;
          if (inductionVariable_0 <= last_0)
            $l$loop_0: do {
              var column = inductionVariable_0;
              inductionVariable_0 = inductionVariable_0 + 1 | 0;
              var dx = column + 0.5 - middleX;
              var dy = row + 0.5 - middleY;
              // Inline function 'kotlin.math.floor' call
              var x = target.ba_1 + (dx * cosine + dy * sine) / tmp10;
              var tmp$ret$9 = Math.floor(x);
              var fromX = numberToInt(tmp$ret$9);
              // Inline function 'kotlin.math.floor' call
              var x_0 = target.ca_1 + (dy * cosine - dx * sine) / squash;
              var tmp$ret$10 = Math.floor(x_0);
              var fromY = numberToInt(tmp$ret$10);
              var tmp_3;
              var tmp_4;
              var progression_1 = target.v9_1;
              var containsLower = progression_1.s_1;
              if (!(fromX <= progression_1.t_1 ? containsLower <= fromX : false)) {
                tmp_4 = true;
              } else {
                var progression_2 = target.w9_1;
                var containsLower_0 = progression_2.s_1;
                tmp_4 = !(fromY <= progression_2.t_1 ? containsLower_0 <= fromY : false);
              }
              if (tmp_4) {
                tmp_3 = true;
              } else {
                tmp_3 = !(picture.wa_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0] === target.t9_1);
              }
              if (tmp_3)
                continue $l$loop_0;
              var color = picture.va_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0];
              if (color === -1)
                continue $l$loop_0;
              if (false) {
                var old = _this__u8e3s4.ea_1[imul_0(row, _this__u8e3s4.fa_1) + column | 0];
                var tmp0 = old & 16711680;
                // Inline function 'kotlin.math.max' call
                var b_3 = color & 16711680;
                var tmp_5 = Math.max(tmp0, b_3);
                var tmp0_0 = old & 65280;
                // Inline function 'kotlin.math.max' call
                var b_4 = color & 65280;
                var tmp_6 = tmp_5 | Math.max(tmp0_0, b_4);
                var tmp0_1 = old & 255;
                // Inline function 'kotlin.math.max' call
                var b_5 = color & 255;
                color = tmp_6 | Math.max(tmp0_1, b_5);
              }
              _this__u8e3s4.cb(column, row, color);
            }
             while (!(column === last_0));
        }
         while (!(row === last));
    }
  } else {
    _this__u8e3s4.ac(left - _this__u8e3s4.ha_1 * 2, floor - thin, right + _this__u8e3s4.ha_1 * 2, floor, 3813672, 1 - up);
  }
  var y = plate - up * (plate + _this__u8e3s4.ha_1 * 16);
  var over = _this__u8e3s4.ha_1 * 2.5;
  var thick = _this__u8e3s4.ha_1 * 6;
  var middle = target.ba_1;
  var tmp0_2 = target.z9_1 * 0.2;
  // Inline function 'kotlin.math.min' call
  var b_6 = _this__u8e3s4.ha_1 * 5;
  var rod = Math.min(tmp0_2, b_6);
  press$cylinder(_this__u8e3s4, middle, rod * 1.5, y - thick - _this__u8e3s4.ha_1 * 14, 5857647);
  press$cylinder(_this__u8e3s4, middle, rod, y - thick, 11450308);
  _this__u8e3s4.bc(left - over, y - thick, right + over, y, 4541528);
  var tmp_7 = left - over;
  var tmp_8 = y - thick;
  var tmp_9 = right + over;
  var tmp_10 = y - thick;
  // Inline function 'kotlin.math.max' call
  var b_7 = _this__u8e3s4.ha_1;
  var tmp$ret$16 = Math.max(1.0, b_7);
  _this__u8e3s4.bc(tmp_7, tmp_8, tmp_9, tmp_10 + tmp$ret$16, 8226454);
  // Inline function 'kotlin.math.max' call
  var b_8 = _this__u8e3s4.ha_1 * 3;
  var stripe = Math.max(2.0, b_8);
  // Inline function 'kotlin.math.max' call
  var b_9 = _this__u8e3s4.ha_1 * 2.2;
  var tmp$ret$18 = Math.max(1.0, b_9);
  var progression_3 = _this__u8e3s4.pa(y - tmp$ret$18, y, _this__u8e3s4.ga_1);
  var inductionVariable_1 = progression_3.s_1;
  var last_1 = progression_3.t_1;
  if (inductionVariable_1 <= last_1)
    do {
      var row_0 = inductionVariable_1;
      inductionVariable_1 = inductionVariable_1 + 1 | 0;
      var progression_4 = _this__u8e3s4.pa(left - over, right + over, _this__u8e3s4.fa_1);
      var inductionVariable_2 = progression_4.s_1;
      var last_2 = progression_4.t_1;
      if (inductionVariable_2 <= last_2)
        do {
          var column_0 = inductionVariable_2;
          inductionVariable_2 = inductionVariable_2 + 1 | 0;
          _this__u8e3s4.cb(column_0, row_0, (column_0 + row_0 | 0) / stripe % 2.0 < 1 ? 15909424 : 1908000);
        }
         while (!(column_0 === last_2));
    }
     while (!(row_0 === last_1));
  _this__u8e3s4.cc(middle, floor, target.z9_1 * 0.6 + _this__u8e3s4.ha_1 * 4, (time - 0.9) / 0.75, 12166792, target.y9_1, 12);
  var tmp_11 = floor - _this__u8e3s4.ha_1 * 2;
  var tmp_12 = _this__u8e3s4.ha_1 * 38;
  var tmp_13 = time - 0.95;
  // Inline function 'kotlin.intArrayOf' call
  var tmp$ret$19 = new Int32Array([picture.va_1[imul_0(target.w9_1.s_1, _this__u8e3s4.fa_1) + target.v9_1.s_1 | 0], 14267482, 9071176]);
  _this__u8e3s4.dc(middle, tmp_11, tmp_12, tmp_13, tmp$ret$19, target.y9_1, VOID, VOID, floor);
}
function movers(_this__u8e3s4, target, time, picture) {
  _init_properties_CosmosActsOnEarth_kt__i6rwzy();
  var left = target.v9_1.s_1;
  var right = target.v9_1.t_1 + 1.0;
  var top = target.w9_1.s_1;
  var floor = target.w9_1.t_1 + 1.0;
  var falling = _this__u8e3s4.na(3.15, 3.95, time);
  var tmp0 = target.w9_1.s_1 + 1 | 0;
  // Inline function 'kotlin.math.min' call
  var b = target.w9_1.t_1;
  var tmp$ret$0 = Math.min(tmp0, b);
  var tmp = imul_0(tmp$ret$0, _this__u8e3s4.fa_1);
  var tmp0_0 = target.v9_1.s_1 + 1 | 0;
  // Inline function 'kotlin.math.min' call
  var b_0 = target.v9_1.t_1;
  var tmp$ret$1 = Math.min(tmp0_0, b_0);
  var wall = _this__u8e3s4.ab(picture.va_1[tmp + tmp$ret$1 | 0], 7234647, 0.3);
  var doorSide = target.ba_1 < _this__u8e3s4.fa_1 / 2.0 ? 1.0 : -1.0;
  var door = doorSide > 0 ? left : right;
  // Inline function 'kotlin.math.max' call
  var a = target.aa_1 * 0.62;
  var tmp0_1 = Math.max(a, 3.0);
  // Inline function 'kotlin.math.min' call
  var b_1 = _this__u8e3s4.ha_1 * 17;
  var tmp0_2 = Math.min(tmp0_1, b_1);
  // Inline function 'kotlin.math.min' call
  var b_2 = target.aa_1 * 0.95;
  var tall = Math.min(tmp0_2, b_2);
  var tmp_0 = Pixel_instance;
  var tmp_1 = Math_instance;
  // Inline function 'kotlin.math.max' call
  var a_0 = tall * 0.8;
  var tmp$ret$5 = Math.max(a_0, 1.0);
  var crew = numberToInt(tmp_0.ia(tmp_1.hb(target.z9_1 / tmp$ret$5), 3.0, 7.0));
  var pieces = imul_0(crew, 2);
  var walk = 0.55;
  var taken = booleanArray(pieces);
  var inductionVariable = 0;
  if (inductionVariable < pieces)
    do {
      var piece = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      taken[movers$slot(pieces, piece)] = time > movers$arrival(crew, piece) + walk;
    }
     while (inductionVariable < pieces);
  if (falling <= 0) {
    $l$block: {
      // Inline function 'dev.macontrol.cosmos.CosmosStage.draw' call
      if (!(1.0 > 0.01) || !(1.0 > 0.01)) {
        break $l$block;
      }
      var middleX = target.ba_1 + 0.0;
      var middleY = target.ca_1 + 0.0;
      // Inline function 'kotlin.math.cos' call
      var cosine = Math.cos(0.0);
      // Inline function 'kotlin.math.sin' call
      var sine = Math.sin(0.0);
      var tmp_2;
      if (0.0 === 0.0) {
        tmp_2 = target.z9_1 / 2 * 1.0;
      } else {
        var tmp_3 = target.da_1 * 1.5;
        // Inline function 'kotlin.math.max' call
        tmp_2 = tmp_3 * Math.max(1.0, 1.0);
      }
      var halfX = tmp_2;
      var halfY = 0.0 === 0.0 ? target.aa_1 / 2 * 1.0 : halfX;
      var progression = _this__u8e3s4.pa(middleY - halfY, middleY + halfY, _this__u8e3s4.ga_1);
      var inductionVariable_0 = progression.s_1;
      var last = progression.t_1;
      if (inductionVariable_0 <= last)
        do {
          var row = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var progression_0 = _this__u8e3s4.pa(middleX - halfX, middleX + halfX, _this__u8e3s4.fa_1);
          var inductionVariable_1 = progression_0.s_1;
          var last_0 = progression_0.t_1;
          if (inductionVariable_1 <= last_0)
            $l$loop_0: do {
              var column = inductionVariable_1;
              inductionVariable_1 = inductionVariable_1 + 1 | 0;
              var dx = column + 0.5 - middleX;
              var dy = row + 0.5 - middleY;
              // Inline function 'kotlin.math.floor' call
              var x = target.ba_1 + (dx * cosine + dy * sine) / 1.0;
              var tmp$ret$10 = Math.floor(x);
              var fromX = numberToInt(tmp$ret$10);
              // Inline function 'kotlin.math.floor' call
              var x_0 = target.ca_1 + (dy * cosine - dx * sine) / 1.0;
              var tmp$ret$11 = Math.floor(x_0);
              var fromY = numberToInt(tmp$ret$11);
              var tmp_4;
              var tmp_5;
              var progression_1 = target.v9_1;
              var containsLower = progression_1.s_1;
              if (!(fromX <= progression_1.t_1 ? containsLower <= fromX : false)) {
                tmp_5 = true;
              } else {
                var progression_2 = target.w9_1;
                var containsLower_0 = progression_2.s_1;
                tmp_5 = !(fromY <= progression_2.t_1 ? containsLower_0 <= fromY : false);
              }
              if (tmp_5) {
                tmp_4 = true;
              } else {
                tmp_4 = !(picture.wa_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0] === target.t9_1);
              }
              if (tmp_4)
                continue $l$loop_0;
              var color = picture.va_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0];
              var along = doorSide > 0 ? fromX + 0.5 - left : right - fromX - 0.5;
              var tmp_6;
              var tmp0_3 = pieces - 1 | 0;
              // Inline function 'kotlin.math.min' call
              var b_3 = numberToInt(along / target.z9_1 * pieces);
              if (!taken[Math.min(tmp0_3, b_3)]) {
                tmp_6 = color;
              } else {
                var tmp_7 = fromY;
                // Inline function 'kotlin.math.max' call
                var b_4 = _this__u8e3s4.ha_1;
                if (tmp_7 >= floor - Math.max(1.0, b_4)) {
                  tmp_6 = _this__u8e3s4.ab(wall, 2759956, 0.55);
                } else {
                  tmp_6 = _this__u8e3s4.ab(wall, 0, (fromY - target.w9_1.s_1 | 0) / target.aa_1 * 0.18);
                }
              }
              var color_0 = tmp_6;
              if (color_0 === -1)
                continue $l$loop_0;
              if (false) {
                var old = _this__u8e3s4.ea_1[imul_0(row, _this__u8e3s4.fa_1) + column | 0];
                var tmp0_4 = old & 16711680;
                // Inline function 'kotlin.math.max' call
                var b_5 = color_0 & 16711680;
                var tmp_8 = Math.max(tmp0_4, b_5);
                var tmp0_5 = old & 65280;
                // Inline function 'kotlin.math.max' call
                var b_6 = color_0 & 65280;
                var tmp_9 = tmp_8 | Math.max(tmp0_5, b_6);
                var tmp0_6 = old & 255;
                // Inline function 'kotlin.math.max' call
                var b_7 = color_0 & 255;
                color_0 = tmp_9 | Math.max(tmp0_6, b_7);
              }
              _this__u8e3s4.cb(column, row, color_0);
            }
             while (!(column === last_0));
        }
         while (!(row === last));
    }
  }
  var open = _this__u8e3s4.na(0.0, 0.25, time) * (1 - _this__u8e3s4.na(2.95, 3.15, time));
  // Inline function 'kotlin.math.max' call
  var b_8 = tall * 0.42;
  var wide = Math.max(1.0, b_8) * open;
  if (open > 0) {
    // Inline function 'kotlin.math.max' call
    var b_9 = _this__u8e3s4.ha_1 * 0.6;
    var post = Math.max(1.0, b_9);
    _this__u8e3s4.bc(doorSide > 0 ? left : right - wide, floor - tall * 1.12, doorSide > 0 ? left + wide : right, floor, 16769702);
    _this__u8e3s4.bc(doorSide > 0 ? left + wide : right - wide - post, floor - tall * 1.12, doorSide > 0 ? left + wide + post : right - wide, floor, 7031344);
  }
  var inductionVariable_2 = 0;
  if (inductionVariable_2 < pieces)
    $l$loop_1: do {
      var piece_0 = inductionVariable_2;
      inductionVariable_2 = inductionVariable_2 + 1 | 0;
      var since = time - movers$arrival(crew, piece_0);
      var goal = movers$place(door, doorSide, target, pieces, piece_0);
      if (since <= 0 || since >= walk * 2 + 0.12)
        continue $l$loop_1;
      var isBack = since > walk + 0.12;
      var tmp_10;
      if (isBack) {
        tmp_10 = 1 - (since - walk - 0.12) / walk;
      } else {
        // Inline function 'kotlin.math.min' call
        var b_10 = since / walk;
        tmp_10 = Math.min(1.0, b_10);
      }
      var way = tmp_10;
      var x_1 = door + (goal - door) * way;
      if (isBack) {
        load(_this__u8e3s4, target, picture, goal, target.z9_1 / pieces, x_1, floor - tall * 1.02, tall * 0.5);
      }
      var tmp_11 = since * 15 + piece_0;
      var tmp_12 = way < 1;
      // Inline function 'kotlin.intArrayOf' call
      var tmp$ret$21 = new Int32Array([3108789, 13660202, 3902042]);
      mover(_this__u8e3s4, x_1, floor, tall, tmp_11, isBack, tmp_12, tmp$ret$21[piece_0 % 3 | 0], target.y9_1 + piece_0 | 0);
    }
     while (inductionVariable_2 < pieces);
  if (falling <= 0)
    return Unit_instance;
  // Inline function 'kotlin.math.max' call
  var b_11 = _this__u8e3s4.ha_1 * 3;
  var brick = Math.max(2.0, b_11);
  var gap = brick > 3 ? 1 : 0;
  var inductionVariable_3 = 0;
  // Inline function 'kotlin.math.ceil' call
  var x_2 = target.aa_1 / brick;
  var tmp$ret$23 = Math.ceil(x_2);
  var last_1 = numberToInt(tmp$ret$23);
  if (inductionVariable_3 < last_1)
    do {
      var row_0 = inductionVariable_3;
      inductionVariable_3 = inductionVariable_3 + 1 | 0;
      var inductionVariable_4 = 0;
      // Inline function 'kotlin.math.ceil' call
      var x_3 = target.z9_1 / brick;
      var tmp$ret$24 = Math.ceil(x_3);
      var last_2 = numberToInt(tmp$ret$24);
      if (inductionVariable_4 < last_2)
        $l$loop_2: do {
          var column_0 = inductionVariable_4;
          inductionVariable_4 = inductionVariable_4 + 1 | 0;
          var x_4 = left + column_0 * brick;
          var y = top + row_0 * brick;
          var tmp0_7 = x_4 - left;
          // Inline function 'kotlin.math.min' call
          var b_12 = right - x_4 - brick;
          var tmp0_8 = Math.min(tmp0_7, b_12);
          // Inline function 'kotlin.math.min' call
          var b_13 = y - top;
          var tmp_13 = Math.min(tmp0_8, b_13);
          // Inline function 'kotlin.math.max' call
          var a_1 = target.da_1;
          var edge = tmp_13 / Math.max(a_1, 1.0);
          var late = Pixel_instance.ia(edge, 0.0, 1.0) * 0.35 + _this__u8e3s4.ma(column_0, row_0, target.y9_1) * 0.15;
          var way_0 = Pixel_instance.ia((falling - late) / 0.5, 0.0, 1.0);
          if (way_0 >= 1)
            continue $l$loop_2;
          var inX = x_4 + (target.ba_1 - x_4) * way_0 * 0.6;
          var tmp0_9 = floor - brick;
          // Inline function 'kotlin.math.min' call
          var b_14 = y + (floor - y) * way_0 * way_0;
          var inY = Math.min(tmp0_9, b_14);
          // Inline function 'kotlin.math.max' call
          var tmp_14 = Math.max(left, inX);
          // Inline function 'kotlin.math.min' call
          var b_15 = inX + brick - gap;
          var tmp_15 = Math.min(right, b_15);
          // Inline function 'kotlin.math.min' call
          var b_16 = inY + brick - gap;
          var tmp$ret$31 = Math.min(floor, b_16);
          _this__u8e3s4.ac(tmp_14, inY, tmp_15, tmp$ret$31, _this__u8e3s4.ab(wall, (row_0 % 2 | 0) === (column_0 % 2 | 0) ? 3878694 : 13681326, 0.22), 1 - way_0 * 0.4);
        }
         while (inductionVariable_4 < last_2);
    }
     while (inductionVariable_3 < last_1);
  _this__u8e3s4.cc(target.ba_1, floor, target.z9_1 * 0.45, falling, 11050122, target.y9_1, 18);
}
function load(_this__u8e3s4, target, picture, piece, share, x, y, size) {
  _init_properties_CosmosActsOnEarth_kt__i6rwzy();
  var tmp0 = size * 1.1;
  // Inline function 'kotlin.math.min' call
  var b = target.aa_1 * 0.4;
  var high = Math.min(tmp0, b);
  var tmp0_0 = size * 1.5;
  // Inline function 'kotlin.math.max' call
  // Inline function 'kotlin.math.min' call
  var b_0 = Math.max(share, size);
  var wide = Math.min(tmp0_0, b_0);
  // Inline function 'kotlin.math.max' call
  var b_1 = _this__u8e3s4.ha_1;
  var tmp$ret$3 = Math.max(1.0, b_1);
  var floor = target.w9_1.t_1 - tmp$ret$3;
  var progression = _this__u8e3s4.pa(y - high, y, _this__u8e3s4.ga_1);
  var inductionVariable = progression.s_1;
  var last = progression.t_1;
  if (inductionVariable <= last)
    do {
      var row = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var progression_0 = _this__u8e3s4.pa(x - wide / 2, x + wide / 2, _this__u8e3s4.fa_1);
      var inductionVariable_0 = progression_0.s_1;
      var last_0 = progression_0.t_1;
      if (inductionVariable_0 <= last_0)
        do {
          var column = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var fromX = numberToInt(piece + (column + 0.5 - x) * share / wide);
          var fromY = numberToInt(floor - (y - row - 0.5) * 1.3);
          var tmp;
          var progression_1 = target.v9_1;
          var containsLower = progression_1.s_1;
          if (fromX <= progression_1.t_1 ? containsLower <= fromX : false) {
            var progression_2 = target.w9_1;
            var containsLower_0 = progression_2.s_1;
            tmp = fromY <= progression_2.t_1 ? containsLower_0 <= fromY : false;
          } else {
            tmp = false;
          }
          if (tmp) {
            _this__u8e3s4.cb(column, row, picture.va_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0]);
          }
        }
         while (!(column === last_0));
    }
     while (!(row === last));
  var tmp_0 = x - wide / 2;
  // Inline function 'kotlin.math.max' call
  var b_2 = _this__u8e3s4.ha_1 * 0.5;
  var tmp$ret$4 = Math.max(1.0, b_2);
  _this__u8e3s4.bc(tmp_0, y - tmp$ret$4, x + wide / 2, y, 8016434);
}
function mover(_this__u8e3s4, x, floor, tall, step, carries, isWalking, suit, seed) {
  _init_properties_CosmosActsOnEarth_kt__i6rwzy();
  var head = tall * 0.13;
  var hip = floor - tall * 0.42;
  var tmp = floor - tall * 0.74;
  var tmp_0;
  if (isWalking) {
    // Inline function 'kotlin.math.sin' call
    // Inline function 'kotlin.math.abs' call
    var x_0 = Math.sin(step);
    tmp_0 = Math.abs(x_0) * tall * 0.04;
  } else {
    tmp_0 = 0.0;
  }
  var neck = tmp - tmp_0;
  var thick = tall * 0.075;
  var tmp_1;
  if (isWalking) {
    // Inline function 'kotlin.math.sin' call
    tmp_1 = Math.sin(step) * tall * 0.2;
  } else {
    tmp_1 = tall * 0.06;
  }
  var swing = tmp_1;
  _this__u8e3s4.eb(new Spot(x, hip), new Spot(x + swing, floor - thick), thick, 2504010);
  _this__u8e3s4.eb(new Spot(x, hip), new Spot(x - swing, floor - thick), thick, 1911356);
  _this__u8e3s4.eb(new Spot(x, hip), new Spot(x, neck), thick * 1.7, suit);
  // Inline function 'kotlin.doubleArrayOf' call
  var indexedObject = new Float64Array([-1.0, 1.0]);
  var inductionVariable = 0;
  var last = indexedObject.length;
  while (inductionVariable < last) {
    var side = indexedObject[inductionVariable];
    inductionVariable = inductionVariable + 1 | 0;
    var hand = carries ? new Spot(x + side * tall * 0.2, neck - tall * 0.26) : new Spot(x + side * tall * 0.14 - swing * side * 0.5, hip);
    _this__u8e3s4.eb(new Spot(x + side * thick, neck + thick), hand, thick * 0.8, _this__u8e3s4.ab(suit, 16777215, 0.15));
  }
  var tmp_2 = neck - head * 1.1;
  // Inline function 'kotlin.intArrayOf' call
  var tmp$ret$4 = new Int32Array([15780000, 13012578, 9067068]);
  _this__u8e3s4.kb(x, tmp_2, head, tmp$ret$4[abs_0(seed) % 3 | 0]);
  _this__u8e3s4.bc(x - head, neck - head * 2.3, x + head, neck - head * 1.4, _this__u8e3s4.ab(suit, 0, 0.2));
}
function wreckers(_this__u8e3s4, target, time, picture) {
  _init_properties_CosmosActsOnEarth_kt__i6rwzy();
  var ground = target.w9_1.t_1 + 1.0;
  var left = target.v9_1.s_1;
  var right = target.v9_1.t_1 + 1.0;
  var top = target.w9_1.s_1;
  var side = target.ba_1 < _this__u8e3s4.fa_1 / 2.0 ? 1.0 : -1.0;
  var wall = side > 0 ? right : left;
  var far = side > 0 ? left : right;
  var falling = Pixel_instance.ia((time - 3.15) / 0.75, 0.0, 1.0);
  var sunk = falling * falling;
  var tmp0 = target.aa_1 * 0.22;
  // Inline function 'kotlin.math.min' call
  var b = _this__u8e3s4.ha_1 * 15;
  var heap = Math.min(tmp0, b);
  var cleaning = _this__u8e3s4.na(4.55, 5.45, time);
  // Inline function 'kotlin.intArrayOf' call
  var colors = new Int32Array([picture.va_1[imul_0(numberToInt(target.ca_1), _this__u8e3s4.fa_1) + numberToInt(target.ba_1) | 0], 9208952, 6051406, 11839636]);
  if (falling < 1) {
    // Inline function 'kotlin.collections.map' call
    var this_0 = get_indices(get_HITS());
    // Inline function 'kotlin.collections.mapTo' call
    var destination = ArrayList_init_$Create$_0(collectionSizeOrDefault(this_0, 10));
    var inductionVariable = this_0.s_1;
    var last = this_0.t_1;
    if (inductionVariable <= last)
      do {
        var item = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        var it = item;
        var tmp$ret$4 = new Spot(wall - side * target.z9_1 * (0.1 + 0.16 * it), top + target.aa_1 * (0.2 + 0.24 * it));
        destination.e(tmp$ret$4);
      }
       while (!(item === last));
    var bites = destination;
    var tmp0_0 = target.z9_1 * 0.36;
    // Inline function 'kotlin.math.min' call
    var b_0 = _this__u8e3s4.ha_1 * 13;
    var biteRadius = Math.min(tmp0_0, b_0) + _this__u8e3s4.ha_1 * 2;
    var tmp0_1 = get_HITS();
    var tmp$ret$6;
    $l$block: {
      // Inline function 'kotlin.collections.lastOrNull' call
      var inductionVariable_0 = tmp0_1.length - 1 | 0;
      if (0 <= inductionVariable_0)
        do {
          var index = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + -1 | 0;
          var element = tmp0_1[index];
          if (element <= time) {
            tmp$ret$6 = element;
            break $l$block;
          }
        }
         while (0 <= inductionVariable_0);
      tmp$ret$6 = null;
    }
    var hit = tmp$ret$6;
    var tmp;
    if (hit == null) {
      tmp = 0.0;
    } else {
      // Inline function 'kotlin.math.max' call
      var b_1 = 1 - (time - hit) / 0.3;
      var tmp_0 = Math.max(0.0, b_1);
      // Inline function 'kotlin.math.sin' call
      var x = time * 70;
      tmp = tmp_0 * Math.sin(x) * _this__u8e3s4.ha_1 * 1.1;
    }
    var shake = tmp;
    var lean = falling > 0 ? (_this__u8e3s4.ja(numberToInt(time * 30), target.y9_1) - 0.5) * _this__u8e3s4.ha_1 * 1.6 : 0.0;
    var cut = _this__u8e3s4.na(1.4, 3.1, time);
    var tmp6 = shake + lean;
    var tmp8 = sunk * target.aa_1;
    $l$block_0: {
      // Inline function 'dev.macontrol.cosmos.CosmosStage.draw' call
      if (!(1.0 > 0.01) || !(1.0 > 0.01)) {
        break $l$block_0;
      }
      var middleX = target.ba_1 + tmp6;
      var middleY = target.ca_1 + tmp8;
      // Inline function 'kotlin.math.cos' call
      var cosine = Math.cos(0.0);
      // Inline function 'kotlin.math.sin' call
      var sine = Math.sin(0.0);
      var tmp_1;
      if (0.0 === 0.0) {
        tmp_1 = target.z9_1 / 2 * 1.0;
      } else {
        var tmp_2 = target.da_1 * 1.5;
        // Inline function 'kotlin.math.max' call
        tmp_1 = tmp_2 * Math.max(1.0, 1.0);
      }
      var halfX = tmp_1;
      var halfY = 0.0 === 0.0 ? target.aa_1 / 2 * 1.0 : halfX;
      var progression = _this__u8e3s4.pa(middleY - halfY, middleY + halfY, _this__u8e3s4.ga_1);
      var inductionVariable_1 = progression.s_1;
      var last_0 = progression.t_1;
      if (inductionVariable_1 <= last_0)
        do {
          var row = inductionVariable_1;
          inductionVariable_1 = inductionVariable_1 + 1 | 0;
          var progression_0 = _this__u8e3s4.pa(middleX - halfX, middleX + halfX, _this__u8e3s4.fa_1);
          var inductionVariable_2 = progression_0.s_1;
          var last_1 = progression_0.t_1;
          if (inductionVariable_2 <= last_1)
            $l$loop_0: do {
              var column = inductionVariable_2;
              inductionVariable_2 = inductionVariable_2 + 1 | 0;
              var dx = column + 0.5 - middleX;
              var dy = row + 0.5 - middleY;
              // Inline function 'kotlin.math.floor' call
              var x_0 = target.ba_1 + (dx * cosine + dy * sine) / 1.0;
              var tmp$ret$14 = Math.floor(x_0);
              var fromX = numberToInt(tmp$ret$14);
              // Inline function 'kotlin.math.floor' call
              var x_1 = target.ca_1 + (dy * cosine - dx * sine) / 1.0;
              var tmp$ret$15 = Math.floor(x_1);
              var fromY = numberToInt(tmp$ret$15);
              var tmp_3;
              var tmp_4;
              var progression_1 = target.v9_1;
              var containsLower = progression_1.s_1;
              if (!(fromX <= progression_1.t_1 ? containsLower <= fromX : false)) {
                tmp_4 = true;
              } else {
                var progression_2 = target.w9_1;
                var containsLower_0 = progression_2.s_1;
                tmp_4 = !(fromY <= progression_2.t_1 ? containsLower_0 <= fromY : false);
              }
              if (tmp_4) {
                tmp_3 = true;
              } else {
                tmp_3 = !(picture.wa_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0] === target.t9_1);
              }
              if (tmp_3)
                continue $l$loop_0;
              var color = picture.va_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0];
              var color_0 = wreckers$paint(sunk, target, ground, bites, time, biteRadius, _this__u8e3s4, left, cut, fromX, fromY, color);
              if (color_0 === -1)
                continue $l$loop_0;
              if (false) {
                var old = _this__u8e3s4.ea_1[imul_0(row, _this__u8e3s4.fa_1) + column | 0];
                var tmp0_2 = old & 16711680;
                // Inline function 'kotlin.math.max' call
                var b_2 = color_0 & 16711680;
                var tmp_5 = Math.max(tmp0_2, b_2);
                var tmp0_3 = old & 65280;
                // Inline function 'kotlin.math.max' call
                var b_3 = color_0 & 65280;
                var tmp_6 = tmp_5 | Math.max(tmp0_3, b_3);
                var tmp0_4 = old & 255;
                // Inline function 'kotlin.math.max' call
                var b_4 = color_0 & 255;
                color_0 = tmp_6 | Math.max(tmp0_4, b_4);
              }
              _this__u8e3s4.cb(column, row, color_0);
            }
             while (!(column === last_1));
        }
         while (!(row === last_0));
    }
    var iterator = bites.g();
    var index_0 = 0;
    while (iterator.h()) {
      var index_1 = index_0;
      index_0 = index_0 + 1 | 0;
      var bite = iterator.i();
      _this__u8e3s4.dc(bite.ka_1, bite.la_1, _this__u8e3s4.ha_1 * 34, time - get_HITS()[index_1], colors, target.y9_1 + index_1 | 0, 18, VOID, ground);
      _this__u8e3s4.cc(bite.ka_1, bite.la_1, biteRadius, (time - get_HITS()[index_1]) / 0.8, 11576724, target.y9_1 + index_1 | 0, 9);
    }
  }
  if (falling > 0 && cleaning < 1) {
    var high = heap * _this__u8e3s4.na(0.3, 1.0, falling) * (1 - cleaning);
    var half = target.z9_1 * 0.62 * (1 - cleaning * 0.7);
    var progression_3 = _this__u8e3s4.pa(target.ba_1 - half, target.ba_1 + half, _this__u8e3s4.fa_1);
    var inductionVariable_3 = progression_3.s_1;
    var last_2 = progression_3.t_1;
    if (inductionVariable_3 <= last_2)
      do {
        var column_0 = inductionVariable_3;
        inductionVariable_3 = inductionVariable_3 + 1 | 0;
        var away = (column_0 + 0.5 - target.ba_1) / half;
        var up = high * (1 - away * away) * (0.75 + _this__u8e3s4.ja(column_0 / 2 | 0, target.y9_1) * 0.4);
        var progression_4 = _this__u8e3s4.pa(ground - up, ground, _this__u8e3s4.ga_1);
        var inductionVariable_4 = progression_4.s_1;
        var last_3 = progression_4.t_1;
        if (inductionVariable_4 <= last_3)
          do {
            var row_0 = inductionVariable_4;
            inductionVariable_4 = inductionVariable_4 + 1 | 0;
            _this__u8e3s4.cb(column_0, row_0, _this__u8e3s4.ab(colors[numberToInt(_this__u8e3s4.ma(column_0 / 2 | 0, row_0 / 2 | 0, target.y9_1) * 4)], 1380622, 0.25 + _this__u8e3s4.ja(column_0, row_0) * 0.2));
          }
           while (!(row_0 === last_3));
      }
       while (!(column_0 === last_2));
  }
  if (falling > 0) {
    _this__u8e3s4.cc(target.ba_1, ground, target.z9_1 * 0.75 + _this__u8e3s4.ha_1 * 6, (time - 3.2) / 1.5, 11116432, target.y9_1, 40);
    _this__u8e3s4.cc(target.ba_1, ground - target.aa_1 * 0.25, target.z9_1 * 0.5 + _this__u8e3s4.ha_1 * 4, (time - 3.3) / 1.2, 12761256, target.y9_1 + 9 | 0, 24);
  }
  var away_0 = 1 - _this__u8e3s4.na(0.0, 0.85, time) + _this__u8e3s4.na(3.7, 4.5, time);
  var outside = side > 0 ? _this__u8e3s4.fa_1 - wall + _this__u8e3s4.ha_1 * 30 : wall + _this__u8e3s4.ha_1 * 30;
  if (away_0 < 1) {
    var tmp_7 = wall + side * (_this__u8e3s4.ha_1 * 11) + side * away_0 * outside;
    var tmp0_5 = top - _this__u8e3s4.ha_1 * 8;
    // Inline function 'kotlin.math.min' call
    var b_5 = ground - _this__u8e3s4.ha_1 * 34;
    var tmp$ret$20 = Math.min(tmp0_5, b_5);
    var tip = new Spot(tmp_7, tmp$ret$20);
    wreckingCrane(_this__u8e3s4, wall + side * (_this__u8e3s4.ha_1 * 24 + away_0 * outside), ground, side, tip, wall + side * away_0 * outside, target.aa_1, time);
    var digger = far - side * (_this__u8e3s4.ha_1 * 9 + away_0 * (side > 0 ? far + _this__u8e3s4.ha_1 * 24 : _this__u8e3s4.fa_1 - far + _this__u8e3s4.ha_1 * 24)) + side * _this__u8e3s4.na(1.4, 3.1, time) * target.z9_1 * 0.35;
    cutter(_this__u8e3s4, digger, ground, side, time > 1.4 && time < 3.1, time, target.y9_1);
  }
  if (time > 4.05) {
    vacuum(_this__u8e3s4, target.ba_1, ground, target.z9_1 * 0.55 + _this__u8e3s4.ha_1 * 5, time - 4.05, colors, target.y9_1);
  }
}
function tracks(_this__u8e3s4, x, ground, half) {
  _init_properties_CosmosActsOnEarth_kt__i6rwzy();
  var radius = _this__u8e3s4.ha_1 * 1.8;
  _this__u8e3s4.eb(new Spot(x - half, ground - radius), new Spot(x + half, ground - radius), radius, 2237739);
  var inductionVariable = 0;
  if (inductionVariable < 4)
    do {
      var wheel = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      _this__u8e3s4.kb(x - half + half * 2 * wheel / 3, ground - radius, radius * 0.55, 5922923);
    }
     while (inductionVariable < 4);
}
function wreckingCrane(_this__u8e3s4, x, ground, side, tip, wall, high, time) {
  _init_properties_CosmosActsOnEarth_kt__i6rwzy();
  var yellow = 15774761;
  var cab = ground - _this__u8e3s4.ha_1 * 4;
  tracks(_this__u8e3s4, x, ground, _this__u8e3s4.ha_1 * 6);
  var foot = new Spot(x - side * _this__u8e3s4.ha_1 * 3, cab - _this__u8e3s4.ha_1 * 5);
  // Inline function 'kotlin.doubleArrayOf' call
  var indexedObject = new Float64Array([-1.0, 1.0]);
  var inductionVariable = 0;
  var last = indexedObject.length;
  while (inductionVariable < last) {
    var shift = indexedObject[inductionVariable];
    inductionVariable = inductionVariable + 1 | 0;
    var tmp = new Spot(foot.ka_1 + shift * _this__u8e3s4.ha_1 * 1.2, foot.la_1);
    var tmp_0 = new Spot(tip.ka_1 + shift * _this__u8e3s4.ha_1 * 0.5, tip.la_1);
    // Inline function 'kotlin.math.max' call
    var b = _this__u8e3s4.ha_1 * 0.45;
    var tmp$ret$1 = Math.max(0.5, b);
    _this__u8e3s4.eb(tmp, tmp_0, tmp$ret$1, yellow);
  }
  var inductionVariable_0 = 0;
  if (inductionVariable_0 < 9)
    do {
      var step = inductionVariable_0;
      inductionVariable_0 = inductionVariable_0 + 1 | 0;
      var a = step / 9.0;
      var b_0 = (step + 1 | 0) / 9.0;
      var turn = (step % 2 | 0) === 0 ? 1.0 : -1.0;
      var tmp_1 = new Spot(foot.ka_1 + (tip.ka_1 - foot.ka_1) * a + turn * _this__u8e3s4.ha_1 * 1.1 * (1 - a), foot.la_1 + (tip.la_1 - foot.la_1) * a);
      var tmp_2 = new Spot(foot.ka_1 + (tip.ka_1 - foot.ka_1) * b_0 - turn * _this__u8e3s4.ha_1 * 1.1 * (1 - b_0), foot.la_1 + (tip.la_1 - foot.la_1) * b_0);
      // Inline function 'kotlin.math.max' call
      var b_1 = _this__u8e3s4.ha_1 * 0.28;
      var tmp$ret$2 = Math.max(0.4, b_1);
      _this__u8e3s4.eb(tmp_1, tmp_2, tmp$ret$2, _this__u8e3s4.ab(yellow, 0, 0.25));
    }
     while (inductionVariable_0 < 9);
  _this__u8e3s4.bc(x - _this__u8e3s4.ha_1 * 7, cab - _this__u8e3s4.ha_1 * 7, x + _this__u8e3s4.ha_1 * 7, cab, yellow);
  _this__u8e3s4.bc(x - _this__u8e3s4.ha_1 * 7, cab - _this__u8e3s4.ha_1 * 1.4, x + _this__u8e3s4.ha_1 * 7, cab, 3816772);
  _this__u8e3s4.bc(x - side * _this__u8e3s4.ha_1 * 1.5 - _this__u8e3s4.ha_1 * 2.5, cab - _this__u8e3s4.ha_1 * 11, x - side * _this__u8e3s4.ha_1 * 1.5 + _this__u8e3s4.ha_1 * 2.5, cab - _this__u8e3s4.ha_1 * 5, 10475760);
  var tmp_3 = new Spot(x + side * _this__u8e3s4.ha_1 * 6, cab - _this__u8e3s4.ha_1 * 7);
  // Inline function 'kotlin.math.max' call
  var b_2 = _this__u8e3s4.ha_1 * 0.25;
  var tmp$ret$3 = Math.max(0.4, b_2);
  _this__u8e3s4.eb(tmp_3, tip, tmp$ret$3, 5264735);
  var tmp0 = get_HITS();
  var tmp$ret$4;
  $l$block: {
    // Inline function 'kotlin.collections.indexOfFirst' call
    var inductionVariable_1 = 0;
    var last_0 = tmp0.length - 1 | 0;
    if (inductionVariable_1 <= last_0)
      do {
        var index = inductionVariable_1;
        inductionVariable_1 = inductionVariable_1 + 1 | 0;
        if (tmp0[index] > time) {
          tmp$ret$4 = index;
          break $l$block;
        }
      }
       while (inductionVariable_1 <= last_0);
    tmp$ret$4 = -1;
  }
  // Inline function 'kotlin.let' call
  var it = tmp$ret$4;
  var next = it < 0 ? get_HITS().length : it;
  var last_1 = next > 0 ? get_HITS()[next - 1 | 0] : 0.5;
  var to = next < get_HITS().length ? get_HITS()[next] : last_1 + 1.2;
  var way = Pixel_instance.ia((time - last_1) / (to - last_1), 0.0, 1.0);
  // Inline function 'kotlin.math.sin' call
  var x_0 = 3.141592653589793 * way;
  var tmp_4 = Math.sin(x_0);
  var tmp_5;
  if (next < get_HITS().length) {
    tmp_5 = 1.0;
  } else {
    // Inline function 'kotlin.math.max' call
    var b_3 = 1 - way;
    tmp_5 = Math.max(0.0, b_3);
  }
  var out = tmp_4 * tmp_5;
  // Inline function 'kotlin.math.min' call
  var b_4 = get_HITS().length - 1 | 0;
  var low = ground - high * (0.8 - 0.24 * Math.min(next, b_4));
  var radius = _this__u8e3s4.ha_1 * 4.2;
  var tmp_6;
  if (next === 0 && time < 0.85) {
    var tmp_7 = tip.ka_1 + side * _this__u8e3s4.ha_1 * 4;
    // Inline function 'kotlin.math.max' call
    var a_0 = tip.la_1 + _this__u8e3s4.ha_1 * 8;
    var tmp$ret$11 = Math.max(a_0, low);
    tmp_6 = new Spot(tmp_7, tmp$ret$11);
  } else {
    var tmp_8 = wall + side * (radius * 0.4 + out * _this__u8e3s4.ha_1 * 22);
    var tmp_9;
    if (next === 0) {
      tmp_9 = 0.0;
    } else {
      // Inline function 'kotlin.math.min' call
      var b_5 = 6 * (1 - way);
      tmp_9 = Math.min(1.0, b_5) * _this__u8e3s4.ha_1 * 0.5;
    }
    var tmp_10 = tmp_8 - side * tmp_9;
    var tmp0_0 = tip.la_1 + _this__u8e3s4.ha_1 * 8;
    // Inline function 'kotlin.math.max' call
    var b_6 = low - out * _this__u8e3s4.ha_1 * 7;
    var tmp$ret$13 = Math.max(tmp0_0, b_6);
    tmp_6 = new Spot(tmp_10, tmp$ret$13);
  }
  var ball = tmp_6;
  // Inline function 'kotlin.math.max' call
  var b_7 = _this__u8e3s4.ha_1 * 0.35;
  var tmp$ret$14 = Math.max(0.5, b_7);
  _this__u8e3s4.eb(tip, ball, tmp$ret$14, 2829877);
  _this__u8e3s4.kb(ball.ka_1, ball.la_1, radius, 2895927);
  _this__u8e3s4.kb(ball.ka_1 - radius * 0.3, ball.la_1 - radius * 0.35, radius * 0.4, 7107712);
}
function cutter(_this__u8e3s4, x, ground, side, isCutting, time, seed) {
  _init_properties_CosmosActsOnEarth_kt__i6rwzy();
  var orange = 14839850;
  var cab = ground - _this__u8e3s4.ha_1 * 4;
  tracks(_this__u8e3s4, x, ground, _this__u8e3s4.ha_1 * 4.5);
  _this__u8e3s4.bc(x - _this__u8e3s4.ha_1 * 5, cab - _this__u8e3s4.ha_1 * 4.5, x + _this__u8e3s4.ha_1 * 5, cab, orange);
  _this__u8e3s4.bc(x - _this__u8e3s4.ha_1 * 2, cab - _this__u8e3s4.ha_1 * 9, x + _this__u8e3s4.ha_1 * 3, cab - _this__u8e3s4.ha_1 * 3.5, 10475760);
  var elbow = new Spot(x + side * _this__u8e3s4.ha_1 * 9, cab - _this__u8e3s4.ha_1 * 11);
  var tmp = x + side * _this__u8e3s4.ha_1 * 14;
  var tmp_0 = ground - _this__u8e3s4.ha_1 * 4;
  var tmp_1;
  if (isCutting) {
    // Inline function 'kotlin.math.sin' call
    var x_0 = time * 9;
    tmp_1 = Math.sin(x_0) * _this__u8e3s4.ha_1;
  } else {
    tmp_1 = 0.0;
  }
  var saw = new Spot(tmp, tmp_0 + tmp_1);
  _this__u8e3s4.eb(new Spot(x + side * _this__u8e3s4.ha_1 * 4, cab - _this__u8e3s4.ha_1 * 4), elbow, _this__u8e3s4.ha_1 * 1.1, orange);
  _this__u8e3s4.eb(elbow, saw, _this__u8e3s4.ha_1 * 0.9, _this__u8e3s4.ab(orange, 0, 0.2));
  _this__u8e3s4.kb(saw.ka_1, saw.la_1, _this__u8e3s4.ha_1 * 3, 12897494);
  var inductionVariable = 0;
  if (inductionVariable < 8)
    do {
      var tooth = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var angle = tooth * 3.141592653589793 / 4 + time * 25;
      // Inline function 'kotlin.math.cos' call
      var tmp$ret$1 = Math.cos(angle);
      var tmp_2 = saw.ka_1 + tmp$ret$1 * _this__u8e3s4.ha_1 * 3;
      // Inline function 'kotlin.math.sin' call
      var tmp$ret$2 = Math.sin(angle);
      _this__u8e3s4.kb(tmp_2, saw.la_1 + tmp$ret$2 * _this__u8e3s4.ha_1 * 3, _this__u8e3s4.ha_1 * 0.6, 9147294);
    }
     while (inductionVariable < 8);
  _this__u8e3s4.kb(saw.ka_1, saw.la_1, _this__u8e3s4.ha_1 * 0.9, 3816772);
  if (!isCutting)
    return Unit_instance;
  _this__u8e3s4.db(saw.ka_1 + side * _this__u8e3s4.ha_1 * 3, saw.la_1, _this__u8e3s4.ha_1 * 5, 16758858, 0.8);
  var inductionVariable_0 = 0;
  if (inductionVariable_0 < 14)
    do {
      var spark = inductionVariable_0;
      inductionVariable_0 = inductionVariable_0 + 1 | 0;
      var beat = time * 3 + _this__u8e3s4.ja(seed, spark);
      var age = beat % 1.0;
      var angle_0 = (_this__u8e3s4.ma(spark, numberToInt(beat), 3) - 0.3) * 1.9;
      var reach = _this__u8e3s4.ha_1 * 17 * age;
      // Inline function 'kotlin.math.cos' call
      var tmp$ret$3 = Math.cos(angle_0);
      var tmp_3 = saw.ka_1 - side * tmp$ret$3 * reach;
      // Inline function 'kotlin.math.sin' call
      var tmp$ret$4 = Math.sin(angle_0);
      _this__u8e3s4.nb(tmp_3, saw.la_1 - tmp$ret$4 * reach + age * age * _this__u8e3s4.ha_1 * 9, _this__u8e3s4.ha_1 * 0.45, (spark % 2 | 0) === 0 ? 16773296 : 16752688, 1 - age);
    }
     while (inductionVariable_0 < 14);
}
function vacuum(_this__u8e3s4, middle, ground, wide, time, colors, seed) {
  _init_properties_CosmosActsOnEarth_kt__i6rwzy();
  var down = _this__u8e3s4.na(0.0, 0.5, time) * (1 - _this__u8e3s4.na(1.45, 1.95, time));
  var tmp;
  if (time > 0.5 && time < 1.45) {
    // Inline function 'kotlin.math.sin' call
    var x = time * 7;
    tmp = Math.sin(x) * _this__u8e3s4.ha_1 * 3;
  } else {
    tmp = 0.0;
  }
  var x_0 = middle + tmp;
  var mouth = -_this__u8e3s4.ha_1 * 12 + (ground - _this__u8e3s4.ha_1 * 7 + _this__u8e3s4.ha_1 * 12) * down;
  var tmp0 = _this__u8e3s4.ha_1 * 3.5;
  // Inline function 'kotlin.math.max' call
  var b = wide * 0.2;
  var neck = Math.max(tmp0, b);
  var high = _this__u8e3s4.ha_1 * 9;
  if (time > 0.35 && time < 1.5) {
    var inductionVariable = 0;
    if (inductionVariable < 54)
      do {
        var piece = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        var age = (time * 2.4 + _this__u8e3s4.ja(seed, piece)) % 1.0;
        var from = (_this__u8e3s4.ma(seed, piece, 2) * 2 - 1) * wide * 1.5;
        var pull = age * age;
        var y = ground - (ground - mouth) * pull - _this__u8e3s4.ma(seed, piece, 4) * _this__u8e3s4.ha_1 * 3 * (1 - age);
        var tmp_0 = x_0 + from * (1 - pull);
        // Inline function 'kotlin.math.sin' call
        var x_1 = age * 9 + piece;
        var tmp_1 = tmp_0 + Math.sin(x_1) * _this__u8e3s4.ha_1;
        var tmp_2 = _this__u8e3s4.ha_1 * (0.5 + _this__u8e3s4.ma(seed, piece, 3) * 0.8);
        var tmp_3 = colors[piece % colors.length | 0];
        // Inline function 'kotlin.math.min' call
        var b_0 = age * 5;
        var tmp$ret$3 = Math.min(1.0, b_0);
        _this__u8e3s4.nb(tmp_1, y, tmp_2, tmp_3, tmp$ret$3);
      }
       while (inductionVariable < 54);
  }
  // Inline function 'kotlin.math.max' call
  var b_1 = _this__u8e3s4.ha_1 * 2.4;
  var ring = Math.max(2.0, b_1);
  var progression = _this__u8e3s4.pa(0.0, mouth - high, _this__u8e3s4.ga_1);
  var inductionVariable_0 = progression.s_1;
  var last = progression.t_1;
  if (inductionVariable_0 <= last)
    do {
      var row = inductionVariable_0;
      inductionVariable_0 = inductionVariable_0 + 1 | 0;
      var up = mouth - high - row;
      // Inline function 'kotlin.math.sin' call
      var x_2 = up / (_this__u8e3s4.ha_1 * 26) + time * 1.5;
      var tmp_4 = Math.sin(x_2);
      var tmp0_0 = up * 0.08;
      // Inline function 'kotlin.math.min' call
      var b_2 = _this__u8e3s4.ha_1 * 5;
      var bend = tmp_4 * Math.min(tmp0_0, b_2);
      var color = (numberToInt(up / ring) % 2 | 0) === 0 ? 5067874 : 7963279;
      var progression_0 = _this__u8e3s4.pa(x_0 + bend - neck, x_0 + bend + neck, _this__u8e3s4.fa_1);
      var inductionVariable_1 = progression_0.s_1;
      var last_0 = progression_0.t_1;
      if (inductionVariable_1 <= last_0)
        do {
          var column = inductionVariable_1;
          inductionVariable_1 = inductionVariable_1 + 1 | 0;
          var across = (column + 0.5 - x_0 - bend) / neck;
          var tmp_5 = across < 0 ? 16777215 : 0;
          // Inline function 'kotlin.math.abs' call
          var x_3 = across + 0.35;
          var tmp$ret$7 = Math.abs(x_3);
          _this__u8e3s4.cb(column, row, _this__u8e3s4.ab(color, tmp_5, tmp$ret$7 * (across < 0 ? 0.12 : 0.4)));
        }
         while (!(column === last_0));
    }
     while (!(row === last));
  _this__u8e3s4.fb(listOf_0([new Spot(x_0 - neck, mouth - high), new Spot(x_0 + neck, mouth - high), new Spot(x_0 + wide, mouth - _this__u8e3s4.ha_1 * 2), new Spot(x_0 + wide, mouth), new Spot(x_0 - wide, mouth), new Spot(x_0 - wide, mouth - _this__u8e3s4.ha_1 * 2)]), 13124923);
  _this__u8e3s4.fb(listOf_0([new Spot(x_0 - neck * 0.7, mouth - high), new Spot(x_0 - neck * 0.2, mouth - high), new Spot(x_0 - wide * 0.45, mouth - _this__u8e3s4.ha_1 * 2), new Spot(x_0 - wide * 0.8, mouth - _this__u8e3s4.ha_1 * 2)]), 15237236);
  var tmp_6 = x_0 - wide;
  // Inline function 'kotlin.math.max' call
  var b_3 = _this__u8e3s4.ha_1 * 1.4;
  var tmp$ret$8 = Math.max(1.0, b_3);
  _this__u8e3s4.bc(tmp_6, mouth - tmp$ret$8, x_0 + wide, mouth, 2303533);
  _this__u8e3s4.bc(x_0 - neck * 1.15, mouth - high - _this__u8e3s4.ha_1 * 1.5, x_0 + neck * 1.15, mouth - high + _this__u8e3s4.ha_1 * 0.5, 2303533);
}
function laser(_this__u8e3s4, target, time, picture) {
  _init_properties_CosmosActsOnEarth_kt__i6rwzy();
  var goal = new Spot(target.ba_1, target.ca_1);
  var base = new Spot(_this__u8e3s4.fa_1 * (goal.ka_1 < _this__u8e3s4.fa_1 / 2.0 ? 0.66 : 0.34), _this__u8e3s4.ga_1 + _this__u8e3s4.ha_1 * 12);
  var hit = 3.1;
  var tmp0 = _this__u8e3s4.ha_1 * 14;
  var tmp0_0 = target.da_1 * 1.25;
  // Inline function 'kotlin.math.min' call
  var b = _this__u8e3s4.ha_1 * 30;
  var tmp0_1 = Math.min(tmp0_0, b);
  // Inline function 'kotlin.math.min' call
  var b_0 = goal.la_1 / 1.95;
  // Inline function 'kotlin.math.max' call
  var b_1 = Math.min(tmp0_1, b_0);
  var size = Math.max(tmp0, b_1);
  var heat = _this__u8e3s4.na(2.85, hit + 0.2, time);
  var burned = _this__u8e3s4.na(hit + 0.1, hit + 0.8, time);
  var gone = _this__u8e3s4.na(4.3, 5.4, time);
  if (gone < 1) {
    $l$block: {
      // Inline function 'dev.macontrol.cosmos.CosmosStage.draw' call
      if (!(1.0 > 0.01) || !(1.0 > 0.01)) {
        break $l$block;
      }
      var middleX = target.ba_1 + 0.0;
      var middleY = target.ca_1 + 0.0;
      // Inline function 'kotlin.math.cos' call
      var cosine = Math.cos(0.0);
      // Inline function 'kotlin.math.sin' call
      var sine = Math.sin(0.0);
      var tmp;
      if (0.0 === 0.0) {
        tmp = target.z9_1 / 2 * 1.0;
      } else {
        var tmp_0 = target.da_1 * 1.5;
        // Inline function 'kotlin.math.max' call
        tmp = tmp_0 * Math.max(1.0, 1.0);
      }
      var halfX = tmp;
      var halfY = 0.0 === 0.0 ? target.aa_1 / 2 * 1.0 : halfX;
      var progression = _this__u8e3s4.pa(middleY - halfY, middleY + halfY, _this__u8e3s4.ga_1);
      var inductionVariable = progression.s_1;
      var last = progression.t_1;
      if (inductionVariable <= last)
        do {
          var row = inductionVariable;
          inductionVariable = inductionVariable + 1 | 0;
          var progression_0 = _this__u8e3s4.pa(middleX - halfX, middleX + halfX, _this__u8e3s4.fa_1);
          var inductionVariable_0 = progression_0.s_1;
          var last_0 = progression_0.t_1;
          if (inductionVariable_0 <= last_0)
            $l$loop_0: do {
              var column = inductionVariable_0;
              inductionVariable_0 = inductionVariable_0 + 1 | 0;
              var dx = column + 0.5 - middleX;
              var dy = row + 0.5 - middleY;
              // Inline function 'kotlin.math.floor' call
              var x = target.ba_1 + (dx * cosine + dy * sine) / 1.0;
              var tmp$ret$7 = Math.floor(x);
              var fromX = numberToInt(tmp$ret$7);
              // Inline function 'kotlin.math.floor' call
              var x_0 = target.ca_1 + (dy * cosine - dx * sine) / 1.0;
              var tmp$ret$8 = Math.floor(x_0);
              var fromY = numberToInt(tmp$ret$8);
              var tmp_1;
              var tmp_2;
              var progression_1 = target.v9_1;
              var containsLower = progression_1.s_1;
              if (!(fromX <= progression_1.t_1 ? containsLower <= fromX : false)) {
                tmp_2 = true;
              } else {
                var progression_2 = target.w9_1;
                var containsLower_0 = progression_2.s_1;
                tmp_2 = !(fromY <= progression_2.t_1 ? containsLower_0 <= fromY : false);
              }
              if (tmp_2) {
                tmp_1 = true;
              } else {
                tmp_1 = !(picture.wa_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0] === target.t9_1);
              }
              if (tmp_1)
                continue $l$loop_0;
              var color = picture.va_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0];
              var tmp0_2 = fromX - goal.ka_1;
              // Inline function 'kotlin.math.hypot' call
              var y = fromY - goal.la_1;
              var tmp_3 = hypot(tmp0_2, y);
              // Inline function 'kotlin.math.max' call
              var a = target.da_1;
              var away = tmp_3 / Math.max(a, 1.0);
              var hot = Pixel_instance.ia(heat * 1.7 - away, 0.0, 1.0);
              var ash = _this__u8e3s4.ab(1774866, 5907476, _this__u8e3s4.ma(fromX, fromY, target.y9_1) * (1 - gone));
              var color_0 = _this__u8e3s4.ab(_this__u8e3s4.ab(_this__u8e3s4.ab(color, 16738864, hot * 0.75), ash, Pixel_instance.ia(burned * 2.2 - away, 0.0, 1.0) * 0.9), _this__u8e3s4.ea_1[imul_0(fromY, _this__u8e3s4.fa_1) + fromX | 0], gone);
              if (color_0 === -1)
                continue $l$loop_0;
              if (false) {
                var old = _this__u8e3s4.ea_1[imul_0(row, _this__u8e3s4.fa_1) + column | 0];
                var tmp0_3 = old & 16711680;
                // Inline function 'kotlin.math.max' call
                var b_2 = color_0 & 16711680;
                var tmp_4 = Math.max(tmp0_3, b_2);
                var tmp0_4 = old & 65280;
                // Inline function 'kotlin.math.max' call
                var b_3 = color_0 & 65280;
                var tmp_5 = tmp_4 | Math.max(tmp0_4, b_3);
                var tmp0_5 = old & 255;
                // Inline function 'kotlin.math.max' call
                var b_4 = color_0 & 255;
                color_0 = tmp_5 | Math.max(tmp0_5, b_4);
              }
              _this__u8e3s4.cb(column, row, color_0);
            }
             while (!(column === last_0));
        }
         while (!(row === last));
    }
  }
  if (time < hit) {
    reticle(_this__u8e3s4, goal, target.da_1 * 1.05 + _this__u8e3s4.ha_1 * 3, time);
  }
  var out = _this__u8e3s4.na(0.0, 0.7, time) * (1 - _this__u8e3s4.na(4.6, 5.3, time));
  var tip = new Spot(base.ka_1 + (goal.ka_1 - base.ka_1) * 0.46 * out, base.la_1 + (goal.la_1 - base.la_1) * 0.46 * out);
  var charge = _this__u8e3s4.na(0.7, 2.05, time);
  var fire = Pixel_instance.ia((time - 2.05) / 1, 0.0, 1.0);
  var dying = _this__u8e3s4.na(hit + 0.35, hit + 0.75, time);
  if (fire > 0 && dying < 1) {
    var way = fire * fire * (3 - 2 * fire);
    var head = new Spot(tip.ka_1 + (goal.ka_1 - tip.ka_1) * way, tip.la_1 + (goal.la_1 - tip.la_1) * way);
    var tmp_6 = _this__u8e3s4.ha_1 * 2.6;
    // Inline function 'kotlin.math.sin' call
    var x_1 = time * 60;
    var thick = tmp_6 * (1 + Math.sin(x_1) * 0.12) * (1 - dying);
    var end = thick * (1 - 0.6 * way);
    _this__u8e3s4.jb(tip, head, thick * 2, 16722460, 0.35, end * 2);
    _this__u8e3s4.jb(tip, head, thick, 16732224, 0.9, end);
    _this__u8e3s4.jb(tip, head, thick * 0.45, 16773354, 1.0, end * 0.45);
    _this__u8e3s4.db(head.ka_1, head.la_1, _this__u8e3s4.ha_1 * 9, 16734784, 0.9);
  }
  if (out > 0) {
    gun(_this__u8e3s4, base, tip, charge * (1 - dying));
  }
  if (charge > 0 && dying < 1) {
    if (time < 2.2) {
      var inductionVariable_1 = 0;
      if (inductionVariable_1 < 34)
        do {
          var spark = inductionVariable_1;
          inductionVariable_1 = inductionVariable_1 + 1 | 0;
          var age = (time * 1.5 + _this__u8e3s4.ja(target.y9_1, spark)) % 1.0;
          var angle = _this__u8e3s4.ma(target.y9_1, spark, 2) * 2 * 3.141592653589793 + age * 2;
          var reach = _this__u8e3s4.ha_1 * 20 * (1 - age) * (0.5 + _this__u8e3s4.ja(spark, 5) * 0.5);
          // Inline function 'kotlin.math.cos' call
          var tmp$ret$16 = Math.cos(angle);
          var tmp_7 = tip.ka_1 + tmp$ret$16 * reach;
          // Inline function 'kotlin.math.sin' call
          var tmp$ret$17 = Math.sin(angle);
          _this__u8e3s4.nb(tmp_7, tip.la_1 + tmp$ret$17 * reach, _this__u8e3s4.ha_1 * 0.55, 16747120, age * charge);
        }
         while (inductionVariable_1 < 34);
    }
    _this__u8e3s4.db(tip.ka_1, tip.la_1, _this__u8e3s4.ha_1 * (5 + 9 * charge), 16724000, charge * (1 - dying));
    var tmp_8 = _this__u8e3s4.ha_1 * 3 * charge * (1 - dying);
    // Inline function 'kotlin.math.sin' call
    var x_2 = time * 45;
    var tmp$ret$18 = Math.sin(x_2);
    _this__u8e3s4.kb(tip.ka_1, tip.la_1, tmp_8 * (1 + tmp$ret$18 * 0.08), 16767180);
  }
  mushroom(_this__u8e3s4, goal, size, time - hit, target.y9_1);
}
function reticle(_this__u8e3s4, goal, size, time) {
  _init_properties_CosmosActsOnEarth_kt__i6rwzy();
  var radius = size * (1 + 1.6 * (1 - _this__u8e3s4.na(0.2, 1.0, time)));
  var share = _this__u8e3s4.na(0.1, 0.5, time) * 0.85;
  // Inline function 'kotlin.math.max' call
  var b = numberToInt(radius * 6);
  var steps = Math.max(24, b);
  var inductionVariable = 0;
  if (inductionVariable < steps)
    $l$loop: do {
      var step = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      if (((imul_0(step, 12) / steps | 0) % 3 | 0) === 0)
        continue $l$loop;
      var angle = step / steps * 2 * 3.141592653589793 + time * 0.8;
      // Inline function 'kotlin.math.cos' call
      var tmp$ret$1 = Math.cos(angle);
      var tmp = numberToInt(goal.ka_1 + tmp$ret$1 * radius);
      // Inline function 'kotlin.math.sin' call
      var tmp$ret$2 = Math.sin(angle);
      _this__u8e3s4.ib(tmp, numberToInt(goal.la_1 + tmp$ret$2 * radius), 16734794, share);
    }
     while (inductionVariable < steps);
  var _iterator__ex2g4s = listOf_0([to(1, 0), to(-1, 0), to(0, 1), to(0, -1)]).g();
  while (_iterator__ex2g4s.h()) {
    var _destruct__k2r9zo = _iterator__ex2g4s.i();
    var dx = _destruct__k2r9zo.i6();
    var dy = _destruct__k2r9zo.j6();
    _this__u8e3s4.eb(new Spot(goal.ka_1 + dx * radius * 0.8, goal.la_1 + dy * radius * 0.8), new Spot(goal.ka_1 + dx * radius * 1.2, goal.la_1 + dy * radius * 1.2), 0.5, 16734794, share);
  }
}
function gun(_this__u8e3s4, base, tip, charge) {
  _init_properties_CosmosActsOnEarth_kt__i6rwzy();
  var tmp0 = tip.ka_1 - base.ka_1;
  // Inline function 'kotlin.math.hypot' call
  var y = tip.la_1 - base.la_1;
  var far = hypot(tmp0, y);
  if (far <= 1)
    return Unit_instance;
  var ux = (tip.ka_1 - base.ka_1) / far;
  var uy = (tip.la_1 - base.la_1) / far;
  gun$barrel(_this__u8e3s4, base, ux, far, uy, 0.0, 0.5, 13.0, 9.0, 4936288);
  gun$barrel(_this__u8e3s4, base, ux, far, uy, 0.42, 0.8, 7.0, 5.0, 6976386);
  gun$barrel(_this__u8e3s4, base, ux, far, uy, 0.74, 1.0, 4.2, 3.2, 9082020);
  var inductionVariable = 0;
  if (inductionVariable < 6)
    do {
      var lamp = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var place = gun$at(base, ux, far, uy, 0.12 + lamp * 0.12, 0.0);
      _this__u8e3s4.kb(place.ka_1, place.la_1, _this__u8e3s4.ha_1 * (1.5 - lamp * 0.15), charge * 6 > lamp ? 16730680 : 2759196);
    }
     while (inductionVariable < 6);
}
function mushroom(_this__u8e3s4, goal, size, time, seed) {
  _init_properties_CosmosActsOnEarth_kt__i6rwzy();
  if (time <= 0)
    return Unit_instance;
  var fade = 1 - _this__u8e3s4.na(1.55, 2.4, time);
  // Inline function 'kotlin.math.min' call
  var b = time / 1.5;
  // Inline function 'kotlin.math.pow' call
  var this_0 = 1 - Math.min(1.0, b);
  var grown = 1 - Math.pow(this_0, 2.4);
  var cool = _this__u8e3s4.na(0.15, 1.5, time);
  _this__u8e3s4.db(goal.ka_1, goal.la_1, size * 3.4, 16773848, 1.5 * (1 - _this__u8e3s4.na(0.0, 0.7, time)));
  var inductionVariable = 0;
  if (inductionVariable < 2)
    do {
      var ring = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var reach = size * (0.3 + grown * (1.7 + ring * 0.35));
      // Inline function 'kotlin.math.max' call
      var b_0 = reach * 7;
      var tmp$ret$2 = Math.max(30.0, b_0);
      var steps = numberToInt(tmp$ret$2);
      var inductionVariable_0 = 0;
      if (inductionVariable_0 < steps)
        do {
          var step = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var angle = step / steps * 2 * 3.141592653589793;
          // Inline function 'kotlin.math.cos' call
          var tmp$ret$3 = Math.cos(angle);
          var tmp = goal.ka_1 + tmp$ret$3 * reach;
          // Inline function 'kotlin.math.sin' call
          var tmp$ret$4 = Math.sin(angle);
          _this__u8e3s4.nb(tmp, goal.la_1 + tmp$ret$4 * reach * 0.3, _this__u8e3s4.ha_1 * 0.9 * (1 - grown * 0.6), 15258292, 0.55 * (1 - _this__u8e3s4.na(0.4, 1.3, time)));
        }
         while (inductionVariable_0 < steps);
    }
     while (inductionVariable < 2);
  var foot = goal.la_1 + size * 0.1;
  var head = goal.la_1 - size * 1.35 * grown;
  var inductionVariable_1 = 0;
  if (inductionVariable_1 < 10)
    do {
      var index = inductionVariable_1;
      inductionVariable_1 = inductionVariable_1 + 1 | 0;
      mushroom$puff(_this__u8e3s4, seed, cool, fade, goal.ka_1 + (index / 9.0 * 2 - 1) * size * 0.85 * grown, foot - size * 0.06, size * 0.2 * grown, index, 0.0);
    }
     while (inductionVariable_1 < 10);
  var inductionVariable_2 = 0;
  if (inductionVariable_2 < 9)
    do {
      var index_0 = inductionVariable_2;
      inductionVariable_2 = inductionVariable_2 + 1 | 0;
      var way = index_0 / 8.0;
      // Inline function 'kotlin.math.pow' call
      var this_1 = way * 2 - 1;
      var thin = 0.2 + 0.1 * Math.pow(this_1, 2);
      // Inline function 'kotlin.math.sin' call
      var x = way * 7 + time * 2;
      var tmp$ret$6 = Math.sin(x);
      var tmp_0 = goal.ka_1 + tmp$ret$6 * size * 0.04;
      var tmp_1 = foot + (head - foot) * way;
      var tmp_2 = size * thin;
      // Inline function 'kotlin.math.min' call
      var b_1 = grown * 1.4;
      var tmp$ret$7 = Math.min(1.0, b_1);
      mushroom$puff(_this__u8e3s4, seed, cool, fade, tmp_0, tmp_1, tmp_2 * tmp$ret$7, index_0 + 20 | 0, way * 0.4);
    }
     while (inductionVariable_2 < 9);
  var inductionVariable_3 = 0;
  if (inductionVariable_3 < 24)
    do {
      var index_1 = inductionVariable_3;
      inductionVariable_3 = inductionVariable_3 + 1 | 0;
      var angle_0 = index_1 / 24.0 * 2 * 3.141592653589793 + time * 0.9;
      // Inline function 'kotlin.math.sin' call
      var x_0 = angle_0 * 2 + index_1;
      var depth = Math.sin(x_0);
      var wide = size * 0.72 * grown;
      // Inline function 'kotlin.math.cos' call
      var tmp$ret$9 = Math.cos(angle_0);
      var tmp_3 = goal.ka_1 + tmp$ret$9 * wide;
      // Inline function 'kotlin.math.sin' call
      var tmp$ret$10 = Math.sin(angle_0);
      mushroom$puff(_this__u8e3s4, seed, cool, fade, tmp_3, head + tmp$ret$10 * wide * 0.36 + depth * _this__u8e3s4.ha_1, size * (0.24 + _this__u8e3s4.ma(seed, index_1, 8) * 0.1) * grown, index_1 + 40 | 0, 0.15 + 0.3 * _this__u8e3s4.ma(seed, index_1, 9));
    }
     while (inductionVariable_3 < 24);
  var inductionVariable_4 = 0;
  if (inductionVariable_4 < 7)
    do {
      var index_2 = inductionVariable_4;
      inductionVariable_4 = inductionVariable_4 + 1 | 0;
      mushroom$puff(_this__u8e3s4, seed, cool, fade, goal.ka_1 + (index_2 / 6.0 * 2 - 1) * size * 0.45 * grown, head - size * 0.16 * grown, size * 0.33 * grown, index_2 + 70 | 0, 0.5);
    }
     while (inductionVariable_4 < 7);
}
function press$cylinder($this_press, middle, half, low, color) {
  $this_press.bc(middle - half, 0.0, middle + half, low, color);
  $this_press.bc(middle - half * 0.6, 0.0, middle - half * 0.25, low, $this_press.ab(color, 16777215, 0.45));
  $this_press.bc(middle + half * 0.6, 0.0, middle + half, low, $this_press.ab(color, 0, 0.35));
}
function movers$arrival(crew, piece) {
  return 0.35 + (piece / crew | 0) * 1.3 + (piece % crew | 0) * 0.1;
}
function movers$slot(pieces, piece) {
  return (imul_0(piece, 11) + 2 | 0) % pieces | 0;
}
function movers$place(door, doorSide, $target, pieces, piece) {
  return door + doorSide * $target.z9_1 * (movers$slot(pieces, piece) + 0.5) / pieces;
}
function wreckers$paint(sunk, $target, ground, bites, $time, biteRadius, $this_wreckers, left, cut, x, y, color) {
  if (y + sunk * $target.aa_1 >= ground)
    return -1;
  var inductionVariable = 0;
  var last = bites.j() - 1 | 0;
  if (inductionVariable <= last)
    $l$loop: do {
      var index = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      if ($time < get_HITS()[index])
        continue $l$loop;
      var tmp0 = x - bites.o(index).ka_1;
      // Inline function 'kotlin.math.hypot' call
      var y_0 = y - bites.o(index).la_1;
      var away = hypot(tmp0, y_0) / biteRadius + ($this_wreckers.ma(x / 2 | 0, y / 2 | 0, $target.y9_1) - 0.5) * 0.35;
      if (away < 0.8)
        return -1;
      if (away < 1)
        return $this_wreckers.ab(color, 1709330, 0.65);
    }
     while (inductionVariable <= last);
  var tmp;
  var tmp_0;
  if ($time > 1.4 && y > ground - $this_wreckers.ha_1 * 5 && (x - left) / $target.z9_1 < cut) {
    // Inline function 'kotlin.math.max' call
    var b = $this_wreckers.ha_1 * 2;
    var tmp$ret$1 = Math.max(2.0, b);
    tmp_0 = !((numberToInt(x / tmp$ret$1) % 3 | 0) === 0);
  } else {
    tmp_0 = false;
  }
  if (tmp_0) {
    tmp = 1511951;
  } else {
    tmp = color;
  }
  return tmp;
}
function gun$at($base, ux, far, uy, way, side) {
  return new Spot($base.ka_1 + ux * far * way - uy * side, $base.la_1 + uy * far * way + ux * side);
}
function gun$barrel($this_gun, $base, ux, far, uy, from, to, nearSize, endSize, color) {
  var near = nearSize * $this_gun.ha_1;
  var end = endSize * $this_gun.ha_1;
  $this_gun.fb(listOf_0([gun$at($base, ux, far, uy, from, -near), gun$at($base, ux, far, uy, to, -end), gun$at($base, ux, far, uy, to, end), gun$at($base, ux, far, uy, from, near)]), color);
  $this_gun.fb(listOf_0([gun$at($base, ux, far, uy, from, -near * 0.7), gun$at($base, ux, far, uy, to, -end * 0.7), gun$at($base, ux, far, uy, to, -end * 0.3), gun$at($base, ux, far, uy, from, -near * 0.3)]), $this_gun.ab(color, 16777215, 0.3));
  $this_gun.fb(listOf_0([gun$at($base, ux, far, uy, from, near * 0.6), gun$at($base, ux, far, uy, to, end * 0.6), gun$at($base, ux, far, uy, to, end), gun$at($base, ux, far, uy, from, near)]), $this_gun.ab(color, 0, 0.4));
  $this_gun.fb(listOf_0([gun$at($base, ux, far, uy, to - 0.03, -end * 1.15), gun$at($base, ux, far, uy, to, -end * 1.15), gun$at($base, ux, far, uy, to, end * 1.15), gun$at($base, ux, far, uy, to - 0.03, end * 1.15)]), 2764601);
}
function mushroom$puff($this_mushroom, $seed, cool, fade, x, y, radius, index, heat) {
  var smoke = $this_mushroom.ab(5588799, 10259066, $this_mushroom.ma($seed, index, 1));
  var fireball = $this_mushroom.ab(16769162, 16738850, $this_mushroom.ma($seed, index, 2));
  var color = $this_mushroom.ab(fireball, smoke, Pixel_instance.ia(cool * 1.5 - heat, 0.0, 1.0));
  $this_mushroom.nb(x, y, radius, $this_mushroom.ab(color, 1708560, 0.3), 0.9 * fade);
  $this_mushroom.nb(x - radius * 0.18, y - radius * 0.2, radius * 0.78, color, 0.9 * fade);
}
var properties_initialized_CosmosActsOnEarth_kt_vulps;
function _init_properties_CosmosActsOnEarth_kt__i6rwzy() {
  if (!properties_initialized_CosmosActsOnEarth_kt_vulps) {
    properties_initialized_CosmosActsOnEarth_kt_vulps = true;
    // Inline function 'kotlin.doubleArrayOf' call
    HITS = new Float64Array([1.35, 2.15, 2.95]);
  }
}
var CosmosAct_PRESS_instance;
var CosmosAct_MOVERS_instance;
var CosmosAct_WRECKERS_instance;
var CosmosAct_LASER_instance;
var CosmosAct_FLEET_instance;
var CosmosAct_MACHINE_MOON_instance;
var CosmosAct_VISITOR_instance;
var CosmosAct_CAT_instance;
function Companion_10() {
}
protoOf(Companion_10).ec = function (thing, scale) {
  var tmp;
  switch (scale.g1_1) {
    case 0:
      tmp = thing.jc_1 ? CosmosAct_CAT_getInstance() : CosmosAct_MACHINE_MOON_getInstance();
      break;
    case 1:
      tmp = thing.jc_1 ? CosmosAct_VISITOR_getInstance() : CosmosAct_MACHINE_MOON_getInstance();
      break;
    case 2:
      tmp = CosmosAct_FLEET_getInstance();
      break;
    case 3:
    case 4:
    case 5:
    case 6:
      tmp = CosmosAct_LASER_getInstance();
      break;
    case 7:
      tmp = CosmosAct_WRECKERS_getInstance();
      break;
    case 8:
    case 9:
    case 10:
      tmp = CosmosAct_MOVERS_getInstance();
      break;
    case 11:
      tmp = CosmosAct_PRESS_getInstance();
      break;
    default:
      noWhenBranchMatchedException();
      break;
  }
  return tmp;
};
var Companion_instance_10;
function Companion_getInstance_10() {
  return Companion_instance_10;
}
var CosmosAct_entriesInitialized;
function CosmosAct_initEntries() {
  if (CosmosAct_entriesInitialized)
    return Unit_instance;
  CosmosAct_entriesInitialized = true;
  CosmosAct_PRESS_instance = new CosmosAct('PRESS', 0, 1.7);
  CosmosAct_MOVERS_instance = new CosmosAct('MOVERS', 1, 4.1);
  CosmosAct_WRECKERS_instance = new CosmosAct('WRECKERS', 2, 6.0);
  CosmosAct_LASER_instance = new CosmosAct('LASER', 3, 5.6);
  CosmosAct_FLEET_instance = new CosmosAct('FLEET', 4, 5.0);
  CosmosAct_MACHINE_MOON_instance = new CosmosAct('MACHINE_MOON', 5, 5.2);
  CosmosAct_VISITOR_instance = new CosmosAct('VISITOR', 6, 5.6);
  CosmosAct_CAT_instance = new CosmosAct('CAT', 7, 2.6);
}
function CosmosAct(name, ordinal, seconds) {
  Enum.call(this, name, ordinal);
  this.nc_1 = seconds;
}
function CosmosTarget(thing, act, x, y, delay, seed) {
  this.t9_1 = thing;
  this.u9_1 = act;
  this.v9_1 = x;
  this.w9_1 = y;
  this.x9_1 = delay;
  this.y9_1 = seed;
  this.z9_1 = (this.v9_1.t_1 - this.v9_1.s_1 | 0) + 1 | 0;
  this.aa_1 = (this.w9_1.t_1 - this.w9_1.s_1 | 0) + 1 | 0;
  this.ba_1 = this.v9_1.s_1 + this.z9_1 / 2;
  this.ca_1 = this.w9_1.s_1 + this.aa_1 / 2;
  var tmp = this;
  var tmp0 = this.z9_1;
  // Inline function 'kotlin.math.max' call
  var b = this.aa_1;
  tmp.da_1 = Math.max(tmp0, b) / 2;
}
function Companion_11() {
  this.oc_1 = 3;
  this.pc_1 = 0.8;
}
protoOf(Companion_11).qc = function (before, after, tree, seed) {
  if (!(before.qa_1 === after.qa_1) || !(before.ra_1 === after.ra_1))
    return null;
  // Inline function 'kotlin.collections.filter' call
  var tmp0 = get_indices_0(before.ua_1);
  // Inline function 'kotlin.collections.filterTo' call
  var destination = ArrayList_init_$Create$();
  var inductionVariable = tmp0.s_1;
  var last = tmp0.t_1;
  if (inductionVariable <= last)
    do {
      var element = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var it = element;
      if (before.ua_1.o(it).fc_1 >= 0 && tree.k9(before.ua_1.o(it).fc_1)) {
        destination.e(element);
      }
    }
     while (!(element === last));
  var gone = destination;
  return gone.p() ? null : new CosmosFall(before, after, gone, seed);
};
var Companion_instance_11;
function Companion_getInstance_11() {
  return Companion_instance_11;
}
function target($this, thing, picture, places, seed, delay) {
  delay = delay === VOID ? 0.0 : delay;
  var tmp0_safe_receiver = places[thing];
  var tmp;
  if (tmp0_safe_receiver == null) {
    tmp = null;
  } else {
    // Inline function 'kotlin.let' call
    tmp = new CosmosTarget(thing, Companion_instance_10.ec(picture.ua_1.o(thing), picture.sa_1), numberRangeToNumber(tmp0_safe_receiver[0], tmp0_safe_receiver[1]), numberRangeToNumber(tmp0_safe_receiver[2], tmp0_safe_receiver[3]), delay, seed + imul_0(thing, 31) | 0);
  }
  return tmp;
}
function bounds($this, picture) {
  // Inline function 'kotlin.arrayOfNulls' call
  var size = picture.ua_1.j();
  var bounds = Array(size);
  var inductionVariable = 0;
  var last = picture.wa_1.length - 1 | 0;
  if (inductionVariable <= last)
    $l$loop_0: do {
      var index = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var owner = picture.wa_1[index];
      if (!(0 <= owner ? owner <= (bounds.length - 1 | 0) : false))
        continue $l$loop_0;
      var x = index % picture.qa_1 | 0;
      var y = index / picture.qa_1 | 0;
      var old = bounds[owner];
      if (old == null) {
        // Inline function 'kotlin.intArrayOf' call
        bounds[owner] = new Int32Array([x, x, y, y]);
        continue $l$loop_0;
      }
      // Inline function 'kotlin.math.min' call
      var a = old[0];
      old[0] = Math.min(a, x);
      // Inline function 'kotlin.math.max' call
      var a_0 = old[1];
      old[1] = Math.max(a_0, x);
      old[3] = y;
    }
     while (inductionVariable <= last);
  return bounds;
}
function dressed($this, picture, gone) {
  var isTown = picture.sa_1.equals(CosmosScale_NEIGHBOURHOOD_getInstance());
  if (!isTown && !picture.sa_1.equals(CosmosScale_STAR_SYSTEM_getInstance()))
    return picture;
  // Inline function 'kotlin.collections.copyOf' call
  // Inline function 'kotlin.js.asDynamic' call
  var owners = picture.wa_1.slice();
  var width = picture.qa_1;
  var places = bounds($this, picture);
  var _iterator__ex2g4s = gone.g();
  $l$loop_0: while (_iterator__ex2g4s.h()) {
    var thing = _iterator__ex2g4s.i();
    var tmp0_elvis_lhs = places[thing];
    var tmp;
    if (tmp0_elvis_lhs == null) {
      continue $l$loop_0;
    } else {
      tmp = tmp0_elvis_lhs;
    }
    var _destruct__k2r9zo = tmp;
    // Inline function 'kotlin.collections.component1' call
    var left = _destruct__k2r9zo[0];
    // Inline function 'kotlin.collections.component2' call
    var right = _destruct__k2r9zo[1];
    // Inline function 'kotlin.collections.component3' call
    var top = _destruct__k2r9zo[2];
    // Inline function 'kotlin.collections.component4' call
    var bottom = _destruct__k2r9zo[3];
    if (!isTown) {
      var tmp0 = (right - left | 0) + 1 | 0;
      // Inline function 'kotlin.math.max' call
      var b = (bottom - top | 0) + 1 | 0;
      var radius = Math.max(tmp0, b) / 2.0;
      // Inline function 'kotlin.math.max' call
      var b_0 = radius * 0.2;
      var reach = radius + Math.max(2.0, b_0);
      var middleX = (left + right | 0) / 2.0;
      var middleY = (top + bottom | 0) / 2.0;
      // Inline function 'kotlin.math.max' call
      var b_1 = numberToInt(middleY - reach);
      var inductionVariable = Math.max(0, b_1);
      var tmp0_0 = picture.ra_1 - 1 | 0;
      // Inline function 'kotlin.math.min' call
      var b_2 = numberToInt(middleY + reach);
      var last = Math.min(tmp0_0, b_2);
      if (inductionVariable <= last)
        do {
          var y = inductionVariable;
          inductionVariable = inductionVariable + 1 | 0;
          // Inline function 'kotlin.math.max' call
          var b_3 = numberToInt(middleX - reach);
          var inductionVariable_0 = Math.max(0, b_3);
          var tmp0_1 = width - 1 | 0;
          // Inline function 'kotlin.math.min' call
          var b_4 = numberToInt(middleX + reach);
          var last_0 = Math.min(tmp0_1, b_4);
          if (inductionVariable_0 <= last_0)
            do {
              var x = inductionVariable_0;
              inductionVariable_0 = inductionVariable_0 + 1 | 0;
              var tmp_0;
              if (owners[imul_0(y, width) + x | 0] < 0) {
                var tmp0_2 = x - middleX;
                // Inline function 'kotlin.math.hypot' call
                var y_0 = y - middleY;
                tmp_0 = hypot(tmp0_2, y_0) < reach;
              } else {
                tmp_0 = false;
              }
              if (tmp_0) {
                owners[imul_0(y, width) + x | 0] = toShort(thing);
              }
            }
             while (!(x === last_0));
        }
         while (!(y === last));
      continue $l$loop_0;
    }
    // Inline function 'kotlin.math.max' call
    var b_5 = top - 14 | 0;
    var tmp$ret$13 = Math.max(0, b_5);
    var rows = numberRangeToNumber(tmp$ret$13, bottom);
    var edge = ArrayDeque_init_$Create$();
    var inductionVariable_1 = rows.s_1;
    var last_1 = rows.t_1;
    if (inductionVariable_1 <= last_1)
      do {
        var y_1 = inductionVariable_1;
        inductionVariable_1 = inductionVariable_1 + 1 | 0;
        var inductionVariable_2 = left;
        if (inductionVariable_2 <= right)
          do {
            var x_0 = inductionVariable_2;
            inductionVariable_2 = inductionVariable_2 + 1 | 0;
            if (owners[imul_0(y_1, width) + x_0 | 0] === thing) {
              edge.e(imul_0(y_1, width) + x_0 | 0);
            }
          }
           while (!(x_0 === right));
      }
       while (!(y_1 === last_1));
    $l$loop_1: while (true) {
      // Inline function 'kotlin.collections.isNotEmpty' call
      if (!!edge.p()) {
        break $l$loop_1;
      }
      var at = edge.a6();
      var inductionVariable_3 = -1;
      if (inductionVariable_3 <= 1)
        do {
          var dy = inductionVariable_3;
          inductionVariable_3 = inductionVariable_3 + 1 | 0;
          var inductionVariable_4 = -1;
          if (inductionVariable_4 <= 1)
            $l$loop_3: do {
              var dx = inductionVariable_4;
              inductionVariable_4 = inductionVariable_4 + 1 | 0;
              var x_1 = (at % width | 0) + dx | 0;
              var y_2 = (at / width | 0) + dy | 0;
              var tmp_1;
              if (dy === 1 && !(dx === 0) || !(left <= x_1 ? x_1 <= right : false)) {
                tmp_1 = true;
              } else {
                var containsLower = rows.s_1;
                tmp_1 = !(y_2 <= rows.t_1 ? containsLower <= y_2 : false);
              }
              if (tmp_1)
                continue $l$loop_3;
              var index = imul_0(y_2, width) + x_1 | 0;
              if (owners[index] >= 0 || picture.xa_1[index])
                continue $l$loop_3;
              owners[index] = toShort(thing);
              edge.e(index);
            }
             while (inductionVariable_4 <= 1);
        }
         while (inductionVariable_3 <= 1);
    }
  }
  return new CosmosPicture(width, picture.ra_1, picture.sa_1, picture.ta_1, picture.ua_1, picture.va_1, owners, picture.xa_1, picture.ya_1, picture.za_1);
}
function clear($this, picture) {
  // Inline function 'kotlin.collections.copyOf' call
  // Inline function 'kotlin.js.asDynamic' call
  var colors = picture.va_1.slice();
  var height = picture.ra_1;
  if (picture.sa_1.equals(CosmosScale_NEIGHBOURHOOD_getInstance())) {
    var inductionVariable = 0;
    if (inductionVariable < height)
      $l$loop: do {
        var y = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        var row = until(imul_0(y, $this.tc_1), imul_0(y + 1 | 0, $this.tc_1));
        var tmp$ret$2;
        $l$block_0: {
          // Inline function 'kotlin.collections.none' call
          var tmp;
          if (isInterface(row, Collection)) {
            tmp = row.p();
          } else {
            tmp = false;
          }
          if (tmp) {
            tmp$ret$2 = true;
            break $l$block_0;
          }
          var inductionVariable_0 = row.s_1;
          var last = row.t_1;
          if (inductionVariable_0 <= last)
            do {
              var element = inductionVariable_0;
              inductionVariable_0 = inductionVariable_0 + 1 | 0;
              var p0 = element;
              if (clear$isHole(picture, $this, p0)) {
                tmp$ret$2 = false;
                break $l$block_0;
              }
            }
             while (!(element === last));
          tmp$ret$2 = true;
        }
        if (tmp$ret$2)
          continue $l$loop;
        // Inline function 'kotlin.collections.filter' call
        // Inline function 'kotlin.collections.filterTo' call
        var destination = ArrayList_init_$Create$();
        var inductionVariable_1 = row.s_1;
        var last_0 = row.t_1;
        if (inductionVariable_1 <= last_0)
          do {
            var element_0 = inductionVariable_1;
            inductionVariable_1 = inductionVariable_1 + 1 | 0;
            var it = element_0;
            if (picture.xa_1[it] && picture.wa_1[it] < 0) {
              destination.e(element_0);
            }
          }
           while (!(element_0 === last_0));
        // Inline function 'kotlin.collections.map' call
        // Inline function 'kotlin.collections.mapTo' call
        var destination_0 = ArrayList_init_$Create$_0(collectionSizeOrDefault(destination, 10));
        var _iterator__ex2g4s = destination.g();
        while (_iterator__ex2g4s.h()) {
          var item = _iterator__ex2g4s.i();
          var tmp$ret$9 = picture.va_1[item];
          destination_0.e(tmp$ret$9);
        }
        // Inline function 'kotlin.collections.sortedBy' call
        // Inline function 'kotlin.comparisons.compareBy' call
        var tmp_0 = CosmosFall$clear$lambda;
        var tmp$ret$11 = new sam$kotlin_Comparator$0_1(tmp_0);
        var sky = sortedWith(destination_0, tmp$ret$11);
        var inductionVariable_2 = row.s_1;
        var last_1 = row.t_1;
        if (inductionVariable_2 <= last_1)
          do {
            var index = inductionVariable_2;
            inductionVariable_2 = inductionVariable_2 + 1 | 0;
            if (clear$isHole(picture, $this, index)) {
              colors[index] = sky.p() ? 1053468 : sky.o(sky.j() / 2 | 0);
            }
          }
           while (!(index === last_1));
      }
       while (inductionVariable < height);
    return colors;
  }
  var isMap = picture.sa_1.h1(CosmosScale_STAR_SYSTEM_getInstance()) > 0 && picture.sa_1.h1(CosmosScale_BUILDING_getInstance()) < 0;
  var directions = listOf_0([to(-1, 0), to(1, 0), to(0, -1), to(0, 1)]);
  // Inline function 'kotlin.collections.map' call
  // Inline function 'kotlin.collections.mapTo' call
  var destination_1 = ArrayList_init_$Create$_0(collectionSizeOrDefault(directions, 10));
  var _iterator__ex2g4s_0 = directions.g();
  while (_iterator__ex2g4s_0.h()) {
    var item_0 = _iterator__ex2g4s_0.i();
    var tmp$ret$14 = clear$steps(colors, picture, $this, height, item_0.g6_1, item_0.h6_1);
    destination_1.e(tmp$ret$14);
  }
  var ways = destination_1;
  var found = new Int32Array(4);
  var weights = new Float64Array(4);
  var inductionVariable_3 = 0;
  var last_2 = colors.length - 1 | 0;
  if (inductionVariable_3 <= last_2)
    $l$loop_2: do {
      var index_0 = inductionVariable_3;
      inductionVariable_3 = inductionVariable_3 + 1 | 0;
      if (!clear$isHole(picture, $this, index_0))
        continue $l$loop_2;
      var x = index_0 % $this.tc_1 | 0;
      var y_0 = index_0 / $this.tc_1 | 0;
      var count = 0;
      var inductionVariable_4 = 0;
      if (inductionVariable_4 < 4)
        $l$loop_1: do {
          var way = inductionVariable_4;
          inductionVariable_4 = inductionVariable_4 + 1 | 0;
          var step = ways.o(way)[index_0];
          if (step <= 0)
            continue $l$loop_1;
          var _destruct__k2r9zo = directions.o(way);
          var dx = _destruct__k2r9zo.i6();
          var dy = _destruct__k2r9zo.j6();
          var mirrorX = x + imul_0(dx, imul_0(2, step) - 1 | 0) | 0;
          var mirrorY = y_0 + imul_0(dy, imul_0(2, step) - 1 | 0) | 0;
          var isInside = mirrorX >= 0 && mirrorY >= 0 && mirrorX < $this.tc_1 && mirrorY < height;
          var mirror = imul_0(mirrorY, $this.tc_1) + mirrorX | 0;
          found[count] = picture.va_1[isInside && picture.wa_1[mirror] < 0 ? mirror : (imul_0(y_0 + imul_0(dy, step) | 0, $this.tc_1) + x | 0) + imul_0(dx, step) | 0];
          var _unary__edvuaz = count;
          count = _unary__edvuaz + 1 | 0;
          weights[_unary__edvuaz] = 1.0 / step;
        }
         while (inductionVariable_4 < 4);
      if (count === 0) {
        colors[index_0] = 1053468;
        continue $l$loop_2;
      }
      var color = found[0];
      if (isMap) {
        var tmp_1 = Pixel_instance.ma(x, y_0, 41);
        // Inline function 'kotlin.collections.sumOf' call
        var sum = 0;
        var progression = until(0, count);
        var inductionVariable_5 = progression.s_1;
        var last_3 = progression.t_1;
        if (inductionVariable_5 <= last_3)
          do {
            var element_1 = inductionVariable_5;
            inductionVariable_5 = inductionVariable_5 + 1 | 0;
            var tmp_2 = sum;
            sum = tmp_2 + weights[element_1];
          }
           while (!(element_1 === last_3));
        var pick = tmp_1 * sum;
        var inductionVariable_6 = 0;
        var last_4 = count;
        if (inductionVariable_6 < last_4)
          $l$loop_3: do {
            var source = inductionVariable_6;
            inductionVariable_6 = inductionVariable_6 + 1 | 0;
            pick = pick - weights[source];
            if (pick <= 0) {
              color = found[source];
              break $l$loop_3;
            }
          }
           while (inductionVariable_6 < last_4);
      } else {
        var sum_0 = weights[0];
        var inductionVariable_7 = 1;
        var last_5 = count;
        if (inductionVariable_7 < last_5)
          do {
            var source_0 = inductionVariable_7;
            inductionVariable_7 = inductionVariable_7 + 1 | 0;
            sum_0 = sum_0 + weights[source_0];
            color = Pixel_instance.ab(color, found[source_0], weights[source_0] / sum_0);
          }
           while (inductionVariable_7 < last_5);
      }
      colors[index_0] = color;
    }
     while (inductionVariable_3 <= last_2);
  return colors;
}
function burn($this, share, stage) {
  var inductionVariable = 0;
  var last = $this.sc_1.va_1.length - 1 | 0;
  if (inductionVariable <= last)
    $l$loop: do {
      var index = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      if ($this.sc_1.xa_1[index] || !$this.xc_1.w($this.sc_1.wa_1[index]))
        continue $l$loop;
      var burn = (share - Pixel_instance.ma(index % $this.tc_1 | 0, index / $this.tc_1 | 0, 9) * 0.6) / 0.35;
      if (burn < 1) {
        stage.ea_1[index] = burn < 0 ? $this.sc_1.va_1[index] : Pixel_instance.ab(16761466, 2757392, burn);
      }
    }
     while (inductionVariable <= last);
}
function settle($this, way, stage) {
  if ($this.ad_1.p()) {
    var inductionVariable = 0;
    var last = stage.ea_1.length - 1 | 0;
    if (inductionVariable <= last)
      do {
        var index = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        stage.ea_1[index] = Pixel_instance.ab($this.zc_1[index], $this.rc_1.va_1[index], way);
      }
       while (inductionVariable <= last);
    return Unit_instance;
  }
  var tmp0_safe_receiver = firstOrNull($this.vc_1);
  var tmp;
  if (tmp0_safe_receiver == null) {
    tmp = null;
  } else {
    // Inline function 'kotlin.let' call
    tmp = $this.zc_1[imul_0(numberToInt(tmp0_safe_receiver.ca_1), $this.tc_1) + numberToInt(tmp0_safe_receiver.ba_1) | 0];
  }
  var tmp1_elvis_lhs = tmp;
  var bare = tmp1_elvis_lhs == null ? 2762274 : tmp1_elvis_lhs;
  // Inline function 'kotlin.collections.map' call
  var this_0 = $this.ad_1;
  // Inline function 'kotlin.collections.mapTo' call
  var destination = ArrayList_init_$Create$_0(collectionSizeOrDefault(this_0, 10));
  var _iterator__ex2g4s = this_0.g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var tmp$ret$4 = item.h6_1.t9_1;
    destination.e(tmp$ret$4);
  }
  var arrived = toSet(destination);
  var inductionVariable_0 = 0;
  var last_0 = stage.ea_1.length - 1 | 0;
  if (inductionVariable_0 <= last_0)
    do {
      var index_0 = inductionVariable_0;
      inductionVariable_0 = inductionVariable_0 + 1 | 0;
      var owner = $this.sc_1.wa_1[index_0];
      stage.ea_1[index_0] = Pixel_instance.ab(owner < 0 || $this.yc_1[owner] ? $this.zc_1[index_0] : bare, arrived.w($this.rc_1.wa_1[index_0]) ? bare : $this.rc_1.va_1[index_0], way);
    }
     while (inductionVariable_0 <= last_0);
  var _iterator__ex2g4s_0 = $this.ad_1.g();
  while (_iterator__ex2g4s_0.h()) {
    var _destruct__k2r9zo = _iterator__ex2g4s_0.i();
    var from = _destruct__k2r9zo.i6();
    var to = _destruct__k2r9zo.j6();
    var left = settle$between(way, from.v9_1.s_1, to.v9_1.s_1);
    // Inline function 'kotlin.math.max' call
    var b = settle$between(way, from.v9_1.t_1, to.v9_1.t_1);
    var right = Math.max(left, b);
    var top = settle$between(way, from.w9_1.s_1, to.w9_1.s_1);
    // Inline function 'kotlin.math.max' call
    var b_0 = settle$between(way, from.w9_1.t_1, to.w9_1.t_1);
    var bottom = Math.max(top, b_0);
    var inductionVariable_1 = top;
    if (inductionVariable_1 <= bottom)
      do {
        var y = inductionVariable_1;
        inductionVariable_1 = inductionVariable_1 + 1 | 0;
        var inductionVariable_2 = left;
        if (inductionVariable_2 <= right)
          do {
            var x = inductionVariable_2;
            inductionVariable_2 = inductionVariable_2 + 1 | 0;
            var across = ((x - left | 0) + 0.5) / ((right - left | 0) + 1 | 0);
            var down = ((y - top | 0) + 0.5) / ((bottom - top | 0) + 1 | 0);
            var old = (imul_0(from.w9_1.s_1 + numberToInt(down * from.aa_1) | 0, $this.tc_1) + from.v9_1.s_1 | 0) + numberToInt(across * from.z9_1) | 0;
            var new_0 = (imul_0(to.w9_1.s_1 + numberToInt(down * to.aa_1) | 0, $this.tc_1) + to.v9_1.s_1 | 0) + numberToInt(across * to.z9_1) | 0;
            if ($this.rc_1.wa_1[new_0] === to.t9_1 || (way < 0.5 && $this.sc_1.wa_1[old] === from.t9_1)) {
              stage.ea_1[imul_0(y, $this.tc_1) + x | 0] = Pixel_instance.ab($this.sc_1.va_1[old], $this.rc_1.va_1[new_0], way);
            }
          }
           while (!(x === right));
      }
       while (!(y === bottom));
  }
}
function sam$kotlin_Comparator$0_1(function_0) {
  this.cd_1 = function_0;
}
protoOf(sam$kotlin_Comparator$0_1).l5 = function (a, b) {
  return this.cd_1(a, b);
};
protoOf(sam$kotlin_Comparator$0_1).compare = function (a, b) {
  return this.l5(a, b);
};
protoOf(sam$kotlin_Comparator$0_1).p1 = function () {
  return this.cd_1;
};
protoOf(sam$kotlin_Comparator$0_1).equals = function (other) {
  var tmp;
  if (!(other == null) ? isInterface(other, Comparator) : false) {
    var tmp_0;
    if (!(other == null) ? isInterface(other, FunctionAdapter) : false) {
      tmp_0 = equals(this.p1(), other.p1());
    } else {
      tmp_0 = false;
    }
    tmp = tmp_0;
  } else {
    tmp = false;
  }
  return tmp;
};
protoOf(sam$kotlin_Comparator$0_1).hashCode = function () {
  return hashCode_0(this.p1());
};
function clear$isHole($picture, this$0, index) {
  return $picture.wa_1[index] >= 0 && this$0.yc_1[$picture.wa_1[index]];
}
function CosmosFall$clear$lambda(a, b) {
  // Inline function 'kotlin.comparisons.compareValuesBy' call
  var tmp = a & 65280;
  var tmp$ret$2 = b & 65280;
  return compareValues(tmp, tmp$ret$2);
}
function clear$steps(colors, $picture, this$0, height, dx, dy) {
  var tmp = 0;
  var tmp_0 = colors.length;
  var tmp_1 = new Int32Array(tmp_0);
  while (tmp < tmp_0) {
    tmp_1[tmp] = -1;
    tmp = tmp + 1 | 0;
  }
  var steps = tmp_1;
  var inductionVariable = 0;
  var last = steps.length - 1 | 0;
  if (inductionVariable <= last)
    $l$loop_0: do {
      var place = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var index = (dx + dy | 0) < 0 ? place : (steps.length - 1 | 0) - place | 0;
      if ($picture.wa_1[index] < 0) {
        steps[index] = 0;
        continue $l$loop_0;
      }
      var x = (index % this$0.tc_1 | 0) + dx | 0;
      var y = (index / this$0.tc_1 | 0) + dy | 0;
      if (x < 0 || y < 0 || x >= this$0.tc_1 || y >= height || steps[imul_0(y, this$0.tc_1) + x | 0] < 0)
        continue $l$loop_0;
      steps[index] = steps[imul_0(y, this$0.tc_1) + x | 0] + 1 | 0;
    }
     while (inductionVariable <= last);
  return steps;
}
function settle$between($way, a, b) {
  return Math_instance.hb(a + (b - a | 0) * $way);
}
function CosmosFall(before, after, gone, seed) {
  this.rc_1 = after;
  this.sc_1 = dressed(this, before, gone);
  this.tc_1 = before.qa_1;
  this.uc_1 = bounds(this, this.sc_1);
  var tmp = this;
  // Inline function 'kotlin.collections.mapIndexedNotNull' call
  var tmp0 = take(gone, 3);
  // Inline function 'kotlin.collections.mapIndexedNotNullTo' call
  var destination = ArrayList_init_$Create$();
  // Inline function 'kotlin.collections.forEachIndexed' call
  var index = 0;
  var _iterator__ex2g4s = tmp0.g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    var index_0 = checkIndexOverflow(_unary__edvuaz);
    var tmp0_safe_receiver = target(this, item, this.sc_1, this.uc_1, seed, index_0 * 0.3);
    if (tmp0_safe_receiver == null)
      null;
    else {
      // Inline function 'kotlin.let' call
      destination.e(tmp0_safe_receiver);
    }
  }
  tmp.vc_1 = destination;
  var tmp_0 = this;
  var tmp0_0 = this.vc_1;
  var tmp$ret$7;
  $l$block: {
    // Inline function 'kotlin.collections.maxOfOrNull' call
    var iterator = tmp0_0.g();
    if (!iterator.h()) {
      tmp$ret$7 = null;
      break $l$block;
    }
    var it = iterator.i();
    var maxValue = it.x9_1 + it.u9_1.nc_1;
    while (iterator.h()) {
      var it_0 = iterator.i();
      var v = it_0.x9_1 + it_0.u9_1.nc_1;
      // Inline function 'kotlin.comparisons.maxOf' call
      var a = maxValue;
      maxValue = Math.max(a, v);
    }
    tmp$ret$7 = maxValue;
  }
  var tmp0_elvis_lhs = tmp$ret$7;
  tmp_0.wc_1 = tmp0_elvis_lhs == null ? 0.6 : tmp0_elvis_lhs;
  var tmp_1 = this;
  var tmp_2 = toSet(gone);
  // Inline function 'kotlin.collections.map' call
  var this_0 = this.vc_1;
  // Inline function 'kotlin.collections.mapTo' call
  var destination_0 = ArrayList_init_$Create$_0(collectionSizeOrDefault(this_0, 10));
  var _iterator__ex2g4s_0 = this_0.g();
  while (_iterator__ex2g4s_0.h()) {
    var item_0 = _iterator__ex2g4s_0.i();
    var tmp$ret$13 = item_0.t9_1;
    destination_0.e(tmp$ret$13);
  }
  tmp_1.xc_1 = minus(tmp_2, toSet(destination_0));
  var tmp_3 = this;
  var tmp_4 = 0;
  var tmp_5 = before.ua_1.j();
  var tmp_6 = booleanArray(tmp_5);
  while (tmp_4 < tmp_5) {
    var tmp_7 = tmp_4;
    tmp_6[tmp_7] = gone.w(tmp_7);
    tmp_4 = tmp_4 + 1 | 0;
  }
  tmp_3.yc_1 = tmp_6;
  this.zc_1 = clear(this, this.sc_1);
  var tmp_8 = this;
  var tmp_9;
  if (before.sa_1.h1(CosmosScale_BUILDING_getInstance()) < 0) {
    tmp_9 = emptyList();
  } else {
    var next = bounds(this, this.rc_1);
    // Inline function 'kotlin.collections.mapNotNull' call
    var tmp0_1 = get_indices_0(before.ua_1);
    // Inline function 'kotlin.collections.mapNotNullTo' call
    var destination_1 = ArrayList_init_$Create$();
    // Inline function 'kotlin.collections.forEach' call
    var inductionVariable = tmp0_1.s_1;
    var last = tmp0_1.t_1;
    if (inductionVariable <= last)
      do {
        var element = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        var tmp0_2 = element;
        var tmp$ret$19;
        $l$block_3: {
          var tmp0_3 = this.rc_1.ua_1;
          var tmp$ret$20;
          $l$block_0: {
            // Inline function 'kotlin.collections.indexOfFirst' call
            var index_1 = 0;
            var _iterator__ex2g4s_1 = tmp0_3.g();
            while (_iterator__ex2g4s_1.h()) {
              var item_1 = _iterator__ex2g4s_1.i();
              if (item_1.fc_1 === before.ua_1.o(tmp0_2).fc_1) {
                tmp$ret$20 = index_1;
                break $l$block_0;
              }
              index_1 = index_1 + 1 | 0;
            }
            tmp$ret$20 = -1;
          }
          var match = tmp$ret$20;
          if (this.yc_1[tmp0_2] || match < 0) {
            tmp$ret$19 = null;
            break $l$block_3;
          }
          var tmp0_elvis_lhs_0 = target(this, tmp0_2, this.sc_1, this.uc_1, seed);
          var tmp_10;
          if (tmp0_elvis_lhs_0 == null) {
            tmp$ret$19 = null;
            break $l$block_3;
          } else {
            tmp_10 = tmp0_elvis_lhs_0;
          }
          var from = tmp_10;
          var tmp1_elvis_lhs = target(this, match, this.rc_1, next, seed);
          var tmp_11;
          if (tmp1_elvis_lhs == null) {
            tmp$ret$19 = null;
            break $l$block_3;
          } else {
            tmp_11 = tmp1_elvis_lhs;
          }
          tmp$ret$19 = to(from, tmp_11);
        }
        var tmp0_safe_receiver_0 = tmp$ret$19;
        if (tmp0_safe_receiver_0 == null)
          null;
        else {
          // Inline function 'kotlin.let' call
          destination_1.e(tmp0_safe_receiver_0);
        }
      }
       while (!(element === last));
    tmp_9 = destination_1;
  }
  tmp_8.ad_1 = tmp_9;
  this.bd_1 = this.wc_1 + 0.8;
}
protoOf(CosmosFall).dd = function (time) {
  if (time <= 0)
    return this.sc_1.va_1;
  if (time >= this.bd_1)
    return this.rc_1.va_1;
  // Inline function 'kotlin.collections.copyOf' call
  // Inline function 'kotlin.js.asDynamic' call
  var tmp$ret$0 = this.zc_1.slice();
  var stage = new CosmosStage(tmp$ret$0, this.tc_1, this.sc_1.ra_1);
  if (time >= this.wc_1) {
    settle(this, Pixel_instance.na(0.0, 1.0, (time - this.wc_1) / 0.8), stage);
    return stage.ea_1;
  }
  var tmp;
  // Inline function 'kotlin.collections.isNotEmpty' call
  if (!this.xc_1.p()) {
    tmp = time < 0.9;
  } else {
    tmp = false;
  }
  if (tmp) {
    burn(this, time / 0.9, stage);
  }
  var _iterator__ex2g4s = this.vc_1.g();
  while (_iterator__ex2g4s.h()) {
    var target = _iterator__ex2g4s.i();
    if (time < target.x9_1) {
      var tmp4 = this.sc_1;
      $l$block: {
        // Inline function 'dev.macontrol.cosmos.CosmosStage.draw' call
        if (!(1.0 > 0.01) || !(1.0 > 0.01)) {
          break $l$block;
        }
        var middleX = target.ba_1 + 0.0;
        var middleY = target.ca_1 + 0.0;
        // Inline function 'kotlin.math.cos' call
        var cosine = Math.cos(0.0);
        // Inline function 'kotlin.math.sin' call
        var sine = Math.sin(0.0);
        var tmp_0;
        if (0.0 === 0.0) {
          tmp_0 = target.z9_1 / 2 * 1.0;
        } else {
          var tmp_1 = target.da_1 * 1.5;
          // Inline function 'kotlin.math.max' call
          tmp_0 = tmp_1 * Math.max(1.0, 1.0);
        }
        var halfX = tmp_0;
        var halfY = 0.0 === 0.0 ? target.aa_1 / 2 * 1.0 : halfX;
        var progression = stage.pa(middleY - halfY, middleY + halfY, stage.ga_1);
        var inductionVariable = progression.s_1;
        var last = progression.t_1;
        if (inductionVariable <= last)
          do {
            var row = inductionVariable;
            inductionVariable = inductionVariable + 1 | 0;
            var progression_0 = stage.pa(middleX - halfX, middleX + halfX, stage.fa_1);
            var inductionVariable_0 = progression_0.s_1;
            var last_0 = progression_0.t_1;
            if (inductionVariable_0 <= last_0)
              $l$loop_0: do {
                var column = inductionVariable_0;
                inductionVariable_0 = inductionVariable_0 + 1 | 0;
                var dx = column + 0.5 - middleX;
                var dy = row + 0.5 - middleY;
                // Inline function 'kotlin.math.floor' call
                var x = target.ba_1 + (dx * cosine + dy * sine) / 1.0;
                var tmp$ret$7 = Math.floor(x);
                var fromX = numberToInt(tmp$ret$7);
                // Inline function 'kotlin.math.floor' call
                var x_0 = target.ca_1 + (dy * cosine - dx * sine) / 1.0;
                var tmp$ret$8 = Math.floor(x_0);
                var fromY = numberToInt(tmp$ret$8);
                var tmp_2;
                var tmp_3;
                var progression_1 = target.v9_1;
                var containsLower = progression_1.s_1;
                if (!(fromX <= progression_1.t_1 ? containsLower <= fromX : false)) {
                  tmp_3 = true;
                } else {
                  var progression_2 = target.w9_1;
                  var containsLower_0 = progression_2.s_1;
                  tmp_3 = !(fromY <= progression_2.t_1 ? containsLower_0 <= fromY : false);
                }
                if (tmp_3) {
                  tmp_2 = true;
                } else {
                  tmp_2 = !(tmp4.wa_1[imul_0(fromY, stage.fa_1) + fromX | 0] === target.t9_1);
                }
                if (tmp_2)
                  continue $l$loop_0;
                var color = tmp4.va_1[imul_0(fromY, stage.fa_1) + fromX | 0];
                if (color === -1)
                  continue $l$loop_0;
                if (false) {
                  var old = stage.ea_1[imul_0(row, stage.fa_1) + column | 0];
                  var tmp0 = old & 16711680;
                  // Inline function 'kotlin.math.max' call
                  var b = color & 16711680;
                  var tmp_4 = Math.max(tmp0, b);
                  var tmp0_0 = old & 65280;
                  // Inline function 'kotlin.math.max' call
                  var b_0 = color & 65280;
                  var tmp_5 = tmp_4 | Math.max(tmp0_0, b_0);
                  var tmp0_1 = old & 255;
                  // Inline function 'kotlin.math.max' call
                  var b_1 = color & 255;
                  color = tmp_5 | Math.max(tmp0_1, b_1);
                }
                stage.cb(column, row, color);
              }
               while (!(column === last_0));
          }
           while (!(row === last));
      }
    }
  }
  var _iterator__ex2g4s_0 = this.vc_1.g();
  while (_iterator__ex2g4s_0.h()) {
    var target_0 = _iterator__ex2g4s_0.i();
    if (time >= target_0.x9_1 && time < target_0.x9_1 + target_0.u9_1.nc_1) {
      stage.ed(target_0, time - target_0.x9_1, this.sc_1);
    }
  }
  return stage.ea_1;
};
function CosmosAct_PRESS_getInstance() {
  CosmosAct_initEntries();
  return CosmosAct_PRESS_instance;
}
function CosmosAct_MOVERS_getInstance() {
  CosmosAct_initEntries();
  return CosmosAct_MOVERS_instance;
}
function CosmosAct_WRECKERS_getInstance() {
  CosmosAct_initEntries();
  return CosmosAct_WRECKERS_instance;
}
function CosmosAct_LASER_getInstance() {
  CosmosAct_initEntries();
  return CosmosAct_LASER_instance;
}
function CosmosAct_FLEET_getInstance() {
  CosmosAct_initEntries();
  return CosmosAct_FLEET_instance;
}
function CosmosAct_MACHINE_MOON_getInstance() {
  CosmosAct_initEntries();
  return CosmosAct_MACHINE_MOON_instance;
}
function CosmosAct_VISITOR_getInstance() {
  CosmosAct_initEntries();
  return CosmosAct_VISITOR_instance;
}
function CosmosAct_CAT_getInstance() {
  CosmosAct_initEntries();
  return CosmosAct_CAT_instance;
}
function get_SLABS() {
  _init_properties_CosmosHouse_kt__jf0y1w();
  return SLABS;
}
var SLABS;
function get_BOOKS() {
  _init_properties_CosmosHouse_kt__jf0y1w();
  return BOOKS;
}
var BOOKS;
function get_PAINTINGS() {
  _init_properties_CosmosHouse_kt__jf0y1w();
  return PAINTINGS;
}
var PAINTINGS;
function get_CHESTS() {
  _init_properties_CosmosHouse_kt__jf0y1w();
  return CHESTS;
}
var CHESTS;
function get_PARCELS() {
  _init_properties_CosmosHouse_kt__jf0y1w();
  return PARCELS;
}
var PARCELS;
function get_PAPERS() {
  _init_properties_CosmosHouse_kt__jf0y1w();
  return PAPERS;
}
var PAPERS;
function get_CRATES() {
  _init_properties_CosmosHouse_kt__jf0y1w();
  return CRATES;
}
var CRATES;
function get_RACKS() {
  _init_properties_CosmosHouse_kt__jf0y1w();
  return RACKS;
}
var RACKS;
function get_BLANKETS() {
  _init_properties_CosmosHouse_kt__jf0y1w();
  return BLANKETS;
}
var BLANKETS;
function get_SOFAS() {
  _init_properties_CosmosHouse_kt__jf0y1w();
  return SOFAS;
}
var SOFAS;
function Box(x0, y0, x1, y1, isOnShelf) {
  isOnShelf = isOnShelf === VOID ? false : isOnShelf;
  this.fd_1 = x0;
  this.gd_1 = y0;
  this.hd_1 = x1;
  this.id_1 = y1;
  this.jd_1 = isOnShelf;
}
protoOf(Box).kd = function () {
  return (this.hd_1 - this.fd_1 | 0) + 1 | 0;
};
protoOf(Box).ld = function () {
  return (this.id_1 - this.gd_1 | 0) + 1 | 0;
};
function Shell(x, width, height, ground) {
  this.md_1 = x;
  this.nd_1 = width;
  this.od_1 = height;
  this.pd_1 = ground;
}
function get_shell(_this__u8e3s4) {
  _init_properties_CosmosHouse_kt__jf0y1w();
  var tmp0 = 24.0 * _this__u8e3s4.td_1;
  // Inline function 'kotlin.math.min' call
  var b = _this__u8e3s4.rd_1 * 0.3;
  var names = Math.min(tmp0, b);
  var tmp0_0 = _this__u8e3s4.rd_1 - names - 8;
  // Inline function 'kotlin.math.min' call
  var b_0 = _this__u8e3s4.sd_1 * 1.8;
  var tmp$ret$1 = Math.min(tmp0_0, b_0);
  var across = _this__u8e3s4.je(tmp$ret$1);
  // Inline function 'kotlin.math.max' call
  var b_1 = _this__u8e3s4.je((_this__u8e3s4.rd_1 - names - across) / 2);
  var tmp$ret$2 = Math.max(3, b_1);
  return new Shell(tmp$ret$2, across, _this__u8e3s4.sd_1 - 12 | 0, _this__u8e3s4.sd_1 - 3 | 0);
}
function get_full(_this__u8e3s4) {
  _init_properties_CosmosHouse_kt__jf0y1w();
  return new Box(3, 3, _this__u8e3s4.rd_1 - 3 | 0, _this__u8e3s4.sd_1 - 3 | 0);
}
function floorShares(_this__u8e3s4, node) {
  _init_properties_CosmosHouse_kt__jf0y1w();
  return _this__u8e3s4.ke(node, floorShares$lambda(_this__u8e3s4, node));
}
function places(_this__u8e3s4, node, scale) {
  _init_properties_CosmosHouse_kt__jf0y1w();
  if (scale.equals(CosmosScale_BUILDING_getInstance())) {
    var tmp = Arrangement_FLOORS_getInstance();
    return _this__u8e3s4.le(tmp, node, places$lambda(_this__u8e3s4, node));
  }
  var tmp_0 = Arrangement_ROOMS_getInstance();
  return _this__u8e3s4.le(tmp_0, node, places$lambda_0(_this__u8e3s4, node));
}
function box(_this__u8e3s4, area, box) {
  _init_properties_CosmosHouse_kt__jf0y1w();
  var x0 = _this__u8e3s4.me(box.fd_1 + area.a8_1 * box.kd());
  var y0 = _this__u8e3s4.me(box.gd_1 + area.b8_1 * box.ld());
  // Inline function 'kotlin.math.max' call
  var b = _this__u8e3s4.me(box.fd_1 + (area.a8_1 + area.c8_1) * box.kd()) - 2 | 0;
  var tmp = Math.max(x0, b);
  // Inline function 'kotlin.math.max' call
  var b_0 = _this__u8e3s4.me(box.gd_1 + (area.b8_1 + area.d8_1) * box.ld()) - 2 | 0;
  var tmp$ret$1 = Math.max(y0, b_0);
  return new Box(x0, y0, tmp, tmp$ret$1, area.b8_1 + area.d8_1 < 0.99);
}
function addDoor(_this__u8e3s4, thing, box, inner) {
  _init_properties_CosmosHouse_kt__jf0y1w();
  return _this__u8e3s4.ne(thing, ((box.fd_1 + box.hd_1 | 0) + 1 | 0) / 2, ((box.gd_1 + box.id_1 | 0) + 1 | 0) / 2, ((inner.fd_1 + inner.hd_1 | 0) + 1 | 0) / 2, ((inner.gd_1 + inner.id_1 | 0) + 1 | 0) / 2, box.kd() / inner.kd(), box.ld() / inner.ld());
}
function drawBuilding(_this__u8e3s4, node) {
  _init_properties_CosmosHouse_kt__jf0y1w();
  var shell = get_shell(_this__u8e3s4);
  var seed = _this__u8e3s4.oe(node);
  var color = wall(seed);
  var things = _this__u8e3s4.pe(node);
  var right = (shell.md_1 + shell.nd_1 | 0) - 1 | 0;
  var ground = shell.pd_1;
  var shaft = 5;
  drawDusk(_this__u8e3s4, ground, _this__u8e3s4.oe(_this__u8e3s4.c9(node)), false);
  var roof = ground - shell.od_1 | 0;
  _this__u8e3s4.qe(shell.md_1 - 1 | 0, roof, shell.nd_1 + 2 | 0, shell.od_1, _this__u8e3s4.ab(color, 330260, 0.25));
  _this__u8e3s4.qe(shell.md_1 - 2 | 0, roof - 1 | 0, shell.nd_1 + 4 | 0, 2, _this__u8e3s4.ab(color, 16777215, 0.2));
  var progression = step(until(shell.md_1 + 3 | 0, shell.md_1 + ((shell.nd_1 + 1 | 0) / 2 | 0) | 0), 5);
  var inductionVariable = progression.s_1;
  var last = progression.t_1;
  var step_0 = progression.u_1;
  if (step_0 > 0 && inductionVariable <= last || (step_0 < 0 && last <= inductionVariable))
    do {
      var x = inductionVariable;
      inductionVariable = inductionVariable + step_0 | 0;
      drawTree(_this__u8e3s4, x, roof - 1 | 0, seed);
    }
     while (!(x === last));
  var tmp = shell.md_1 + _this__u8e3s4.je(shell.nd_1 * 0.62) | 0;
  // Inline function 'kotlin.math.max' call
  var b = _this__u8e3s4.je(shell.nd_1 * 0.16);
  var tmp$ret$0 = Math.max(5, b);
  drawHouse(_this__u8e3s4, tmp, tmp$ret$0, roof - 1 | 0, 4, seed, null, VOID, color);
  _this__u8e3s4.qe(shell.md_1, roof + 1 | 0, shaft, shell.od_1 - 1 | 0, 1448744);
  var progression_0 = step(until(roof + 1 | 0, ground), 2);
  var inductionVariable_0 = progression_0.s_1;
  var last_0 = progression_0.t_1;
  var step_1 = progression_0.u_1;
  if (step_1 > 0 && inductionVariable_0 <= last_0 || (step_1 < 0 && last_0 <= inductionVariable_0))
    do {
      var y = inductionVariable_0;
      inductionVariable_0 = inductionVariable_0 + step_1 | 0;
      _this__u8e3s4.re(shell.md_1 + 2 | 0, y, 3753052);
    }
     while (!(y === last_0));
  var inside = new Box((shell.md_1 + shaft | 0) + 1 | 0, roof + 1 | 0, right, ground);
  // Inline function 'kotlin.collections.forEachIndexed' call
  var index = 0;
  var _iterator__ex2g4s = places(_this__u8e3s4, node, CosmosScale_BUILDING_getInstance()).g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    var index_0 = checkIndexOverflow(_unary__edvuaz);
    var box_0 = box(_this__u8e3s4, item, inside);
    var high = box_0.ld();
    var hasTwoLines = high >= imul_0(_this__u8e3s4.ud_1, 2);
    _this__u8e3s4.se(shell.md_1, box_0.id_1 + 1 | 0, shell.nd_1, 1, _this__u8e3s4.ab(color, 16777215, 0.32), index_0);
    _this__u8e3s4.se(shell.md_1, box_0.gd_1, shaft, high, 1448744, index_0);
    drawHome(_this__u8e3s4, box_0, things.o(index_0), CosmosScale_BUILDING_getInstance(), index_0, 0);
    _this__u8e3s4.zd_1.e(new Tag(index_0, right + 4 | 0, box_0.gd_1 + high / 2 - (hasTwoLines ? _this__u8e3s4.ud_1 : _this__u8e3s4.ud_1 / 2 | 0), (_this__u8e3s4.rd_1 - right | 0) - 5 | 0, VOID, VOID, VOID, VOID, !hasTwoLines, VOID, right + 2 | 0));
    if (things.o(index_0).jc_1) {
      addDoor(_this__u8e3s4, index_0, box_0, get_full(_this__u8e3s4));
    }
  }
  _this__u8e3s4.qe((shell.md_1 + (shell.nd_1 / 2 | 0) | 0) - 2 | 0, ground - 1 | 0, 5, 1, 16767370);
  drawTree(_this__u8e3s4, 1, ground, seed);
  var tmp0 = _this__u8e3s4.rd_1 - 3 | 0;
  // Inline function 'kotlin.math.min' call
  var b_0 = right + 6 | 0;
  var tmp$ret$3 = Math.min(tmp0, b_0);
  drawLamp(_this__u8e3s4, tmp$ret$3, ground);
}
function drawInside(_this__u8e3s4, node, scale) {
  _init_properties_CosmosHouse_kt__jf0y1w();
  var things = _this__u8e3s4.pe(node);
  var slab = get_SLABS()[0];
  if (scale.equals(CosmosScale_ROOM_getInstance())) {
    furnish(_this__u8e3s4, new Box(1, 1, _this__u8e3s4.rd_1 - 2 | 0, _this__u8e3s4.sd_1 - 2 | 0), _this__u8e3s4.oe(node), null, false, null);
    _this__u8e3s4.qe(0, 0, _this__u8e3s4.rd_1, 1, slab);
    _this__u8e3s4.qe(0, 0, 1, _this__u8e3s4.sd_1, slab);
    _this__u8e3s4.qe(_this__u8e3s4.rd_1 - 1 | 0, 0, 1, _this__u8e3s4.sd_1, slab);
    _this__u8e3s4.qe(0, _this__u8e3s4.sd_1 - 2 | 0, _this__u8e3s4.rd_1, 2, 6177328);
  } else {
    _this__u8e3s4.qe(0, 0, _this__u8e3s4.rd_1, _this__u8e3s4.sd_1, slab);
  }
  fill(_this__u8e3s4.yd_1, false);
  // Inline function 'kotlin.collections.forEachIndexed' call
  var index = 0;
  var _iterator__ex2g4s = places(_this__u8e3s4, node, scale).g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    var index_0 = checkIndexOverflow(_unary__edvuaz);
    var box_0 = box(_this__u8e3s4, item, get_full(_this__u8e3s4));
    drawHome(_this__u8e3s4, box_0, things.o(index_0), scale, index_0, 0);
    if (scale.equals(CosmosScale_ROOM_getInstance())) {
      var inductionVariable = box_0.gd_1;
      var tmp0 = box_0.id_1;
      // Inline function 'kotlin.math.min' call
      var b = _this__u8e3s4.sd_1 - 1 | 0;
      var last = Math.min(tmp0, b);
      if (inductionVariable <= last)
        do {
          var y = inductionVariable;
          inductionVariable = inductionVariable + 1 | 0;
          var inductionVariable_0 = box_0.fd_1;
          var tmp0_0 = box_0.hd_1;
          // Inline function 'kotlin.math.min' call
          var b_0 = _this__u8e3s4.rd_1 - 1 | 0;
          var last_0 = Math.min(tmp0_0, b_0);
          if (inductionVariable_0 <= last_0)
            do {
              var x = inductionVariable_0;
              inductionVariable_0 = inductionVariable_0 + 1 | 0;
              _this__u8e3s4.xd_1[imul_0(y, _this__u8e3s4.rd_1) + x | 0] = toShort(index_0);
            }
             while (!(x === last_0));
        }
         while (!(y === last));
    }
    _this__u8e3s4.zd_1.e(new Tag(index_0, box_0.fd_1 + 1 | 0, box_0.gd_1 + 1 | 0, (box_0.hd_1 - box_0.fd_1 | 0) - 1 | 0, VOID, true, box_0.ld(), true));
    if (things.o(index_0).jc_1) {
      addDoor(_this__u8e3s4, index_0, box_0, get_full(_this__u8e3s4));
    }
  }
}
function drawHome(_this__u8e3s4, box_0, thing, scale, owner, depth) {
  _init_properties_CosmosHouse_kt__jf0y1w();
  if (box_0.kd() < 1 || box_0.ld() < 1)
    return Unit_instance;
  if (scale.equals(CosmosScale_ROOM_getInstance()))
    return drawCrate(_this__u8e3s4, box_0, thing, owner);
  var inner = thing.jc_1 ? _this__u8e3s4.pe(thing.fc_1) : emptyList();
  if (inner.p() || box_0.kd() < 12 || box_0.ld() < 6 || depth > 2)
    return furnish(_this__u8e3s4, box_0, thing.kc_1, owner, thing.jc_1, thing.jc_1 ? null : Companion_instance_15.te(thing.hc_1));
  var next = scale.xe(1);
  if (scale.equals(CosmosScale_FLAT_getInstance())) {
    furnish(_this__u8e3s4, box_0, thing.kc_1, owner, false, null);
  } else {
    var tmp = box_0.kd();
    var tmp_0 = box_0.ld();
    var tmp_1 = get_SLABS();
    // Inline function 'kotlin.math.min' call
    var b = depth + 1 | 0;
    var tmp$ret$0 = Math.min(3, b);
    _this__u8e3s4.se(box_0.fd_1, box_0.gd_1, tmp, tmp_0, tmp_1[tmp$ret$0], owner);
  }
  var _iterator__ex2g4s = zip(places(_this__u8e3s4, thing.fc_1, next), inner).g();
  while (_iterator__ex2g4s.h()) {
    var _destruct__k2r9zo = _iterator__ex2g4s.i();
    var place = _destruct__k2r9zo.i6();
    var home = _destruct__k2r9zo.j6();
    drawHome(_this__u8e3s4, box(_this__u8e3s4, place, box_0), home, next, owner, depth + 1 | 0);
  }
}
function drawCrate(_this__u8e3s4, box, thing, owner) {
  _init_properties_CosmosHouse_kt__jf0y1w();
  // Inline function 'kotlin.math.max' call
  var b = _this__u8e3s4.me(box.kd() * 0.86);
  var across = Math.max(1, b);
  var tmp0 = box.ld() * 0.8;
  // Inline function 'kotlin.math.min' call
  var b_0 = across * 0.75;
  var tmp$ret$1 = Math.min(tmp0, b_0);
  // Inline function 'kotlin.math.max' call
  var b_1 = _this__u8e3s4.me(tmp$ret$1);
  var up = Math.max(1, b_1);
  var x = box.fd_1 + ((box.kd() - across | 0) >> 1) | 0;
  var y = (box.id_1 - up | 0) + 1 | 0;
  var color = thing.jc_1 ? get_CHESTS()[thing.kc_1 % 4 | 0] : get_PARCELS()[thing.kc_1 % 3 | 0];
  if (box.jd_1) {
    _this__u8e3s4.se(box.fd_1 - 1 | 0, box.id_1 + 1 | 0, box.kd() + 2 | 0, 1, 9068351, owner);
  }
  _this__u8e3s4.se(x, y, across, up, color, owner);
  if (up > 2) {
    _this__u8e3s4.se(x, y, across, 1, _this__u8e3s4.ab(color, 16777215, 0.3), owner);
    if (across > 3) {
      _this__u8e3s4.se((x + across | 0) - 1 | 0, y, 1, up, _this__u8e3s4.ab(color, 0, 0.35), owner);
    }
  }
  if (up <= 3 || across <= 4)
    return Unit_instance;
  if (thing.jc_1) {
    var lid = y + _this__u8e3s4.je(up * 0.36) | 0;
    _this__u8e3s4.se(x, lid, across, 1, _this__u8e3s4.ab(color, 0, 0.45), owner);
    _this__u8e3s4.se((x + (across >> 1) | 0) - 1 | 0, lid, 2, 2, 15255654, owner);
  } else {
    var tmp = x + _this__u8e3s4.je(across * 0.44) | 0;
    // Inline function 'kotlin.math.max' call
    var b_2 = _this__u8e3s4.je(across * 0.12);
    var tmp$ret$3 = Math.max(1, b_2);
    _this__u8e3s4.se(tmp, y, tmp$ret$3, up, _this__u8e3s4.ab(color, 16777215, 0.35), owner);
  }
}
function furnish(_this__u8e3s4, box, seed, owner, isHome, kind) {
  _init_properties_CosmosHouse_kt__jf0y1w();
  if (box.kd() < 3 || box.ld() < 3)
    return _this__u8e3s4.se(box.fd_1, box.gd_1, box.kd(), box.ld(), 9072466, owner);
  var center = ((box.fd_1 + box.hd_1 | 0) + 1 | 0) / 2;
  var wall = get_PAPERS()[seed % 6 | 0];
  var lit = _this__u8e3s4.ab(wall, 16768922, 0.3);
  var dark = _this__u8e3s4.ab(wall, 658710, 0.45);
  var tmp0 = box.kd() * 0.62;
  // Inline function 'kotlin.math.max' call
  var b = box.ld();
  var reach = Math.max(tmp0, b);
  var inductionVariable = box.gd_1;
  var last = box.id_1;
  if (inductionVariable <= last)
    do {
      var y = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var inductionVariable_0 = box.fd_1;
      var last_0 = box.hd_1;
      if (inductionVariable_0 <= last_0)
        do {
          var x = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var tmp0_0 = x + 0.5 - center;
          // Inline function 'kotlin.math.hypot' call
          var y_0 = (y - box.gd_1 | 0) * 1.25;
          var tmp$ret$1 = hypot(tmp0_0, y_0);
          _this__u8e3s4.ye(x, y, _this__u8e3s4.ab(lit, dark, _this__u8e3s4.ia(tmp$ret$1 / reach, 0.0, 1.0)), owner);
        }
         while (!(x === last_0));
    }
     while (!(y === last));
  var tmp0_1 = box.ld() / 17;
  // Inline function 'kotlin.math.min' call
  var b_0 = box.kd() / 15;
  var tmp$ret$2 = Math.min(tmp0_1, b_0);
  // Inline function 'kotlin.math.max' call
  var b_1 = _this__u8e3s4.me(tmp$ret$2);
  var unit = Math.max(1, b_1);
  var across = box.kd() / unit | 0;
  var up = box.ld() / unit | 0;
  var left = box.fd_1 + ((box.kd() - imul_0(across, unit) | 0) >> 1) | 0;
  var top = (box.id_1 + 1 | 0) - imul_0(up, unit) | 0;
  var ground = up - 1 | 0;
  var tmp = _this__u8e3s4.je(center);
  // Inline function 'kotlin.math.max' call
  var b_2 = unit >> 1;
  var tmp$ret$4 = Math.max(1, b_2);
  _this__u8e3s4.se(tmp, box.gd_1, tmp$ret$4, imul_0(unit, 2), 2763312, owner);
  _this__u8e3s4.se((_this__u8e3s4.je(center) - unit | 0) + (unit >> 1) | 0, box.gd_1 + unit | 0, imul_0(unit, 2) - 1 | 0, unit, 16773312, owner);
  if (up < 6 || (!isHome && kind == null))
    return Unit_instance;
  if (up > 10 && across > 14) {
    var x_0 = 4;
    while ((x_0 + 6 | 0) < (across - 2 | 0)) {
      var chance = _this__u8e3s4.ma(seed, x_0, 7);
      if (abs_0((x_0 + 2 | 0) - (across >> 1) | 0) >= 4) {
        if (chance < 0.5) {
          furnish$put(_this__u8e3s4, left, unit, top, owner, x_0, 3, 6, 5, 15260864);
          furnish$put(_this__u8e3s4, left, unit, top, owner, x_0 + 1 | 0, 4, 4, 3, 1715276);
          furnish$put(_this__u8e3s4, left, unit, top, owner, x_0 + 3 | 0, 4, 1, 3, 15260864);
          furnish$put(_this__u8e3s4, left, unit, top, owner, (x_0 + 1 | 0) + _this__u8e3s4.je(chance * 6) | 0, 4, 1, 1, 16772797);
        } else if (chance < 0.8) {
          furnish$put(_this__u8e3s4, left, unit, top, owner, x_0, 4, 4, 3, 14271630);
          furnish$put(_this__u8e3s4, left, unit, top, owner, x_0 + 1 | 0, 5, 2, 1, get_PAINTINGS()[x_0 % 3 | 0]);
        }
      }
      x_0 = x_0 + (11 + _this__u8e3s4.je(_this__u8e3s4.ma(seed, x_0, 2) * 9) | 0) | 0;
    }
  }
  var x_1 = {_v: 1};
  var count = {_v: 0};
  if (!(kind == null) && !equals(kind, Kind_OTHER_getInstance())) {
    while ((x_1._v + 3 | 0) < across && count._v < 60) {
      count._v = count._v + 1 | 0;
      switch (kind.g1_1) {
        case 0:
          furnish$place(x_1, across, _this__u8e3s4, seed, 4, furnish$lambda(ground, _this__u8e3s4, left, unit, top, owner));
          break;
        case 1:
          furnish$place(x_1, across, _this__u8e3s4, seed, 7, furnish$lambda_0(up, ground, count, _this__u8e3s4, left, unit, top, owner));
          break;
        case 3:
          furnish$place(x_1, across, _this__u8e3s4, seed, 5, furnish$lambda_1(ground, _this__u8e3s4, left, unit, top, owner));
          break;
        case 5:
          furnish$place(x_1, across, _this__u8e3s4, seed, 4, furnish$lambda_2(up, ground, _this__u8e3s4, seed, left, unit, top, owner));
          break;
        default:
          var tmp_0 = _this__u8e3s4.ze(seed, count._v);
          // Inline function 'kotlin.math.min' call

          var a = up - 4 | 0;
          var tmp$ret$5 = Math.min(a, 9);
          var high = 2 + _this__u8e3s4.je(tmp_0 * tmp$ret$5) | 0;
          furnish$place(x_1, across, _this__u8e3s4, seed, 4, furnish$lambda_3(kind, ground, high, count, _this__u8e3s4, left, unit, top, owner));
          break;
      }
    }
    return Unit_instance;
  }
  while ((x_1._v + 2 | 0) < across && count._v < 20) {
    count._v = count._v + 1 | 0;
    switch (_this__u8e3s4.je(_this__u8e3s4.ma(seed, count._v, 5) * 7)) {
      case 0:
        furnish$place(x_1, across, _this__u8e3s4, seed, 7, furnish$lambda_4(ground, seed, _this__u8e3s4, left, unit, top, owner));
        break;
      case 1:
        furnish$place(x_1, across, _this__u8e3s4, seed, 6, furnish$lambda_5(seed, ground, _this__u8e3s4, left, unit, top, owner));
        break;
      case 2:
        furnish$place(x_1, across, _this__u8e3s4, seed, 5, furnish$lambda_6(ground, _this__u8e3s4, left, unit, top, owner));
        break;
      case 3:
        if (up > 7) {
          furnish$place(x_1, across, _this__u8e3s4, seed, 4, furnish$lambda_7(up, ground, _this__u8e3s4, seed, left, unit, top, owner));
        }

        break;
      case 4:
        furnish$place(x_1, across, _this__u8e3s4, seed, 2, furnish$lambda_8(ground, _this__u8e3s4, left, unit, top, owner));
        break;
      case 5:
        if (up > 9) {
          furnish$place(x_1, across, _this__u8e3s4, seed, 4, furnish$lambda_9(ground, _this__u8e3s4, left, unit, top, owner));
        }

        break;
      default:
        furnish$place(x_1, across, _this__u8e3s4, seed, 4, furnish$lambda_10(ground, _this__u8e3s4, left, unit, top, owner));
        break;
    }
  }
}
function floorShares$lambda($this_floorShares, $node) {
  return function () {
    var things = $this_floorShares.pe($node);
    // Inline function 'kotlin.collections.fold' call
    var accumulator = 0.0;
    var _iterator__ex2g4s = things.g();
    while (_iterator__ex2g4s.h()) {
      var element = _iterator__ex2g4s.i();
      accumulator = accumulator + toNumber(element.ic_1);
    }
    var total = accumulator;
    var tmp;
    if (things.p()) {
      return emptyList();
    }
    var tmp0 = 0.9 / things.j();
    // Inline function 'kotlin.math.min' call
    var b = ($this_floorShares.ud_1 + 2 | 0) / ($this_floorShares.sd_1 * 0.8);
    var least = Math.min(tmp0, b);
    // Inline function 'kotlin.collections.map' call
    // Inline function 'kotlin.collections.mapTo' call
    var destination = ArrayList_init_$Create$_0(collectionSizeOrDefault(things, 10));
    var _iterator__ex2g4s_0 = things.g();
    while (_iterator__ex2g4s_0.h()) {
      var item = _iterator__ex2g4s_0.i();
      // Inline function 'kotlin.Long.div' call
      var this_0 = item.ic_1;
      // Inline function 'kotlin.math.max' call
      var b_0 = toNumber(this_0) / total;
      var tmp$ret$5 = Math.max(least, b_0);
      destination.e(tmp$ret$5);
    }
    var shares = destination;
    var excess = sum(shares) - 1;
    // Inline function 'kotlin.collections.fold' call
    var accumulator_0 = 0.0;
    var _iterator__ex2g4s_1 = shares.g();
    while (_iterator__ex2g4s_1.h()) {
      var element_0 = _iterator__ex2g4s_1.i();
      var sum_0 = accumulator_0;
      // Inline function 'kotlin.math.max' call
      var b_1 = element_0 - least;
      accumulator_0 = sum_0 + Math.max(0.0, b_1);
    }
    var room = accumulator_0;
    // Inline function 'kotlin.collections.map' call
    // Inline function 'kotlin.collections.mapTo' call
    var destination_0 = ArrayList_init_$Create$_0(collectionSizeOrDefault(shares, 10));
    var _iterator__ex2g4s_2 = shares.g();
    while (_iterator__ex2g4s_2.h()) {
      var item_0 = _iterator__ex2g4s_2.i();
      // Inline function 'kotlin.math.max' call
      var b_2 = item_0 - least;
      var tmp$ret$13 = item_0 - excess * Math.max(0.0, b_2) / (room > 0 ? room : 1.0);
      destination_0.e(tmp$ret$13);
    }
    return destination_0;
  };
}
function places$lambda($this_places, $node) {
  return function () {
    var y = 1.0;
    // Inline function 'kotlin.collections.map' call
    var this_0 = floorShares($this_places, $node);
    // Inline function 'kotlin.collections.mapTo' call
    var destination = ArrayList_init_$Create$_0(collectionSizeOrDefault(this_0, 10));
    var _iterator__ex2g4s = this_0.g();
    while (_iterator__ex2g4s.h()) {
      var item = _iterator__ex2g4s.i();
      y = y - item;
      var tmp$ret$2 = new Area(0.0, y, 1.0, item);
      destination.e(tmp$ret$2);
    }
    return destination;
  };
}
function places$lambda_0($this_places, $node) {
  return function () {
    var things = $this_places.pe($node);
    // Inline function 'kotlin.collections.fold' call
    var accumulator = 0.0;
    var _iterator__ex2g4s = things.g();
    while (_iterator__ex2g4s.h()) {
      var element = _iterator__ex2g4s.i();
      accumulator = accumulator + toNumber(element.ic_1);
    }
    var total = accumulator;
    var least = things.j() <= 2 ? 0.16 : 0.03;
    // Inline function 'kotlin.collections.map' call
    // Inline function 'kotlin.collections.mapTo' call
    var destination = ArrayList_init_$Create$_0(collectionSizeOrDefault(things, 10));
    var _iterator__ex2g4s_0 = things.g();
    while (_iterator__ex2g4s_0.h()) {
      var item = _iterator__ex2g4s_0.i();
      // Inline function 'kotlin.Long.div' call
      var this_0 = item.ic_1;
      // Inline function 'kotlin.math.max' call
      var b = toNumber(this_0) / total;
      var tmp$ret$4 = Math.max(least, b);
      destination.e(tmp$ret$4);
    }
    var shares = destination;
    var sum_0 = sum(shares);
    var tmp;
    if (things.j() > 2) {
      // Inline function 'kotlin.collections.map' call
      var this_1 = $this_places.af(shares, new Area(0.0, 0.0, 2.0, 1.0));
      // Inline function 'kotlin.collections.mapTo' call
      var destination_0 = ArrayList_init_$Create$_0(collectionSizeOrDefault(this_1, 10));
      var _iterator__ex2g4s_1 = this_1.g();
      while (_iterator__ex2g4s_1.h()) {
        var item_0 = _iterator__ex2g4s_1.i();
        var tmp$ret$9 = new Area(item_0.a8_1 / 2, item_0.b8_1, item_0.c8_1 / 2, item_0.d8_1);
        destination_0.e(tmp$ret$9);
      }
      return destination_0;
    }
    var x = 0.0;
    // Inline function 'kotlin.collections.map' call
    // Inline function 'kotlin.collections.mapTo' call
    var destination_1 = ArrayList_init_$Create$_0(collectionSizeOrDefault(shares, 10));
    var _iterator__ex2g4s_2 = shares.g();
    while (_iterator__ex2g4s_2.h()) {
      var item_1 = _iterator__ex2g4s_2.i();
      // Inline function 'kotlin.also' call
      var this_2 = new Area(x, 0.0, item_1 / sum_0, 1.0);
      x = x + this_2.c8_1;
      destination_1.e(this_2);
    }
    return destination_1;
  };
}
function furnish$put($this_furnish, left, unit, top, $owner, x, y, width, height, color) {
  return $this_furnish.se(left + imul_0(x, unit) | 0, top + imul_0(y, unit) | 0, imul_0(width, unit), imul_0(height, unit), color, $owner);
}
function furnish$place(x, across, $this_furnish, $seed, width, draw) {
  if ((x._v + width | 0) > (across - 1 | 0))
    return Unit_instance;
  draw(x._v);
  x._v = x._v + ((width + 1 | 0) + $this_furnish.je($this_furnish.ze($seed, x._v) * 3) | 0) | 0;
}
function furnish$shelf(ground, $this_furnish, $seed, left, unit, top, $owner, x, high) {
  furnish$put($this_furnish, left, unit, top, $owner, x, (ground - high | 0) + 1 | 0, 4, high, 5914412);
  var nestedFirst = (ground - high | 0) + 2 | 0;
  var inductionVariable = nestedFirst;
  var last = getProgressionLastElement(nestedFirst, ground, 2);
  if (inductionVariable <= last)
    do {
      var y = inductionVariable;
      inductionVariable = inductionVariable + 2 | 0;
      var inductionVariable_0 = 0;
      if (inductionVariable_0 < 4)
        do {
          var b = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          furnish$put($this_furnish, left, unit, top, $owner, x + b | 0, y, 1, 1, get_BOOKS()[$this_furnish.je($this_furnish.ma(x + b | 0, y, $seed) * 5)]);
        }
         while (inductionVariable_0 < 4);
    }
     while (!(y === last));
}
function furnish$lambda($ground, $this_furnish, $left, $unit, $top, $owner) {
  return function (it) {
    furnish$put($this_furnish, $left, $unit, $top, $owner, it, $ground - 1 | 0, 4, 2, 7221048);
    furnish$put($this_furnish, $left, $unit, $top, $owner, it, $ground - 3 | 0, 1, 2, 9060169);
    return Unit_instance;
  };
}
function furnish$lambda_0($up, $ground, $count, $this_furnish, $left, $unit, $top, $owner) {
  return function (it) {
    // Inline function 'kotlin.math.min' call
    var b = $up - 5 | 0;
    var high = Math.min(5, b);
    furnish$put($this_furnish, $left, $unit, $top, $owner, it, ($ground - high | 0) - 1 | 0, 6, high, 14271630);
    var tmp = it + 1 | 0;
    var tmp_0 = $ground - high | 0;
    // Inline function 'kotlin.math.max' call
    var b_0 = high - 2 | 0;
    var tmp$ret$1 = Math.max(1, b_0);
    furnish$put($this_furnish, $left, $unit, $top, $owner, tmp, tmp_0, 4, tmp$ret$1, get_PAINTINGS()[$count._v % 3 | 0]);
    furnish$put($this_furnish, $left, $unit, $top, $owner, it + 1 | 0, $ground - 1 | 0, 1, 2, 6965812);
    furnish$put($this_furnish, $left, $unit, $top, $owner, it + 4 | 0, $ground - 1 | 0, 1, 2, 6965812);
    return Unit_instance;
  };
}
function furnish$lambda_1($ground, $this_furnish, $left, $unit, $top, $owner) {
  return function (it) {
    furnish$put($this_furnish, $left, $unit, $top, $owner, it, $ground - 4 | 0, 4, 5, 2827312);
    furnish$put($this_furnish, $left, $unit, $top, $owner, it + 1 | 0, $ground - 3 | 0, 2, 1, 10127040);
    furnish$put($this_furnish, $left, $unit, $top, $owner, it + 1 | 0, $ground - 1 | 0, 2, 1, 10127040);
    return Unit_instance;
  };
}
function furnish$lambda_2($up, $ground, $this_furnish, $seed, $left, $unit, $top, $owner) {
  return function (it) {
    // Inline function 'kotlin.math.min' call
    var a = $up - 3 | 0;
    var tmp$ret$0 = Math.min(a, 8);
    furnish$shelf($ground, $this_furnish, $seed, $left, $unit, $top, $owner, it, tmp$ret$0);
    return Unit_instance;
  };
}
function furnish$lambda_3($kind, $ground, $high, $count, $this_furnish, $left, $unit, $top, $owner) {
  return function (it) {
    var isArchive = equals($kind, Kind_ARCHIVE_getInstance());
    furnish$put($this_furnish, $left, $unit, $top, $owner, it, ($ground - $high | 0) + 1 | 0, 4, $high, (isArchive ? get_CRATES() : get_RACKS())[$count._v % 3 | 0]);
    var tmp;
    if (isArchive) {
      furnish$put($this_furnish, $left, $unit, $top, $owner, it + 1 | 0, ($ground - $high | 0) + 1 | 0, 1, $high, 14269836);
      tmp = Unit_instance;
    } else {
      var progression = step(until(0, $high), 2);
      var inductionVariable = progression.s_1;
      var last = progression.t_1;
      var step_0 = progression.u_1;
      var tmp_0;
      if (step_0 > 0 && inductionVariable <= last || (step_0 < 0 && last <= inductionVariable)) {
        do {
          var y = inductionVariable;
          inductionVariable = inductionVariable + step_0 | 0;
          furnish$put($this_furnish, $left, $unit, $top, $owner, (it + 1 | 0) + (($count._v + y | 0) % 2 | 0) | 0, $ground - y | 0, 1, 1, !((y % 4 | 0) === 0) ? 7332000 : 8374527);
        }
         while (!(y === last));
        tmp_0 = Unit_instance;
      }
      tmp = tmp_0;
    }
    return Unit_instance;
  };
}
function furnish$lambda_4($ground, $seed, $this_furnish, $left, $unit, $top, $owner) {
  return function (it) {
    furnish$put($this_furnish, $left, $unit, $top, $owner, it, $ground - 1 | 0, 7, 2, 9198140);
    furnish$put($this_furnish, $left, $unit, $top, $owner, it, $ground - 2 | 0, 7, 1, get_BLANKETS()[$seed % 3 | 0]);
    furnish$put($this_furnish, $left, $unit, $top, $owner, it, $ground - 3 | 0, 2, 1, 15789282);
    return Unit_instance;
  };
}
function furnish$lambda_5($seed, $ground, $this_furnish, $left, $unit, $top, $owner) {
  return function (it) {
    var color = get_SOFAS()[$seed % 3 | 0];
    furnish$put($this_furnish, $left, $unit, $top, $owner, it, $ground - 1 | 0, 6, 2, color);
    furnish$put($this_furnish, $left, $unit, $top, $owner, it, $ground - 3 | 0, 1, 2, $this_furnish.ab(color, 16777215, 0.15));
    furnish$put($this_furnish, $left, $unit, $top, $owner, it + 5 | 0, $ground - 3 | 0, 1, 2, $this_furnish.ab(color, 0, 0.2));
    furnish$put($this_furnish, $left, $unit, $top, $owner, it + 1 | 0, $ground - 2 | 0, 4, 1, $this_furnish.ab(color, 16777215, 0.2));
    return Unit_instance;
  };
}
function furnish$lambda_6($ground, $this_furnish, $left, $unit, $top, $owner) {
  return function (it) {
    furnish$put($this_furnish, $left, $unit, $top, $owner, it, $ground - 2 | 0, 5, 1, 11105868);
    furnish$put($this_furnish, $left, $unit, $top, $owner, it, $ground - 1 | 0, 1, 2, 8016438);
    furnish$put($this_furnish, $left, $unit, $top, $owner, it + 4 | 0, $ground - 1 | 0, 1, 2, 8016438);
    furnish$put($this_furnish, $left, $unit, $top, $owner, it + 2 | 0, $ground - 3 | 0, 1, 1, 16752506);
    return Unit_instance;
  };
}
function furnish$lambda_7($up, $ground, $this_furnish, $seed, $left, $unit, $top, $owner) {
  return function (it) {
    // Inline function 'kotlin.math.min' call
    var a = $up - 3 | 0;
    var tmp$ret$0 = Math.min(a, 7);
    furnish$shelf($ground, $this_furnish, $seed, $left, $unit, $top, $owner, it, tmp$ret$0);
    return Unit_instance;
  };
}
function furnish$lambda_8($ground, $this_furnish, $left, $unit, $top, $owner) {
  return function (it) {
    furnish$put($this_furnish, $left, $unit, $top, $owner, it, $ground, 2, 1, 11561279);
    furnish$put($this_furnish, $left, $unit, $top, $owner, it, $ground - 2 | 0, 2, 2, 5216860);
    furnish$put($this_furnish, $left, $unit, $top, $owner, it, $ground - 3 | 0, 1, 1, 6994034);
    return Unit_instance;
  };
}
function furnish$lambda_9($ground, $this_furnish, $left, $unit, $top, $owner) {
  return function (it) {
    furnish$put($this_furnish, $left, $unit, $top, $owner, it, $ground - 8 | 0, 4, 9, 3811872);
    furnish$put($this_furnish, $left, $unit, $top, $owner, it + 1 | 0, $ground - 7 | 0, 2, 7, 6965812);
    furnish$put($this_furnish, $left, $unit, $top, $owner, it + 2 | 0, $ground - 4 | 0, 1, 1, 15255654);
    return Unit_instance;
  };
}
function furnish$lambda_10($ground, $this_furnish, $left, $unit, $top, $owner) {
  return function (it) {
    furnish$put($this_furnish, $left, $unit, $top, $owner, it, $ground - 1 | 0, 4, 2, 4864816);
    furnish$put($this_furnish, $left, $unit, $top, $owner, it, $ground - 4 | 0, 4, 3, 1382431);
    furnish$put($this_furnish, $left, $unit, $top, $owner, it + 1 | 0, $ground - 3 | 0, 2, 1, 7321832);
    return Unit_instance;
  };
}
var properties_initialized_CosmosHouse_kt_nnch52;
function _init_properties_CosmosHouse_kt__jf0y1w() {
  if (!properties_initialized_CosmosHouse_kt_nnch52) {
    properties_initialized_CosmosHouse_kt_nnch52 = true;
    // Inline function 'kotlin.intArrayOf' call
    SLABS = new Int32Array([14274749, 11906202, 9406328, 7301730]);
    // Inline function 'kotlin.intArrayOf' call
    BOOKS = new Int32Array([13194826, 5212848, 14267482, 6987888, 14998731]);
    // Inline function 'kotlin.intArrayOf' call
    PAINTINGS = new Int32Array([6067128, 8366186, 12085852]);
    // Inline function 'kotlin.intArrayOf' call
    CHESTS = new Int32Array([9198140, 7175500, 5008012, 9064282]);
    // Inline function 'kotlin.intArrayOf' call
    PARCELS = new Int32Array([12096094, 11108687, 13084271]);
    // Inline function 'kotlin.intArrayOf' call
    PAPERS = new Int32Array([7035466, 5203058, 6122066, 7361884, 5920888, 8022608]);
    // Inline function 'kotlin.intArrayOf' call
    CRATES = new Int32Array([11108687, 9399104, 12096094]);
    // Inline function 'kotlin.intArrayOf' call
    RACKS = new Int32Array([3555919, 2897731, 4279900]);
    // Inline function 'kotlin.intArrayOf' call
    BLANKETS = new Int32Array([8365769, 11563130, 10137737]);
    // Inline function 'kotlin.intArrayOf' call
    SOFAS = new Int32Array([4160120, 10115656, 5925530]);
  }
}
function Circle(x, y, radius) {
  this.bf_1 = x;
  this.cf_1 = y;
  this.df_1 = radius;
}
function Plot(x, width, height) {
  this.ef_1 = x;
  this.ff_1 = width;
  this.gf_1 = height;
}
var Arrangement_UNIVERSE_instance;
var Arrangement_GALAXY_instance;
var Arrangement_SYSTEM_instance;
var Arrangement_COUNTRY_instance;
var Arrangement_TOWN_instance;
var Arrangement_FLOORS_instance;
var Arrangement_ROOMS_instance;
var Arrangement_entriesInitialized;
function Arrangement_initEntries() {
  if (Arrangement_entriesInitialized)
    return Unit_instance;
  Arrangement_entriesInitialized = true;
  Arrangement_UNIVERSE_instance = new Arrangement('UNIVERSE', 0);
  Arrangement_GALAXY_instance = new Arrangement('GALAXY', 1);
  Arrangement_SYSTEM_instance = new Arrangement('SYSTEM', 2);
  Arrangement_COUNTRY_instance = new Arrangement('COUNTRY', 3);
  Arrangement_TOWN_instance = new Arrangement('TOWN', 4);
  Arrangement_FLOORS_instance = new Arrangement('FLOORS', 5);
  Arrangement_ROOMS_instance = new Arrangement('ROOMS', 6);
}
function Arrangement(name, ordinal) {
  Enum.call(this, name, ordinal);
}
function Companion_12() {
  this.hf_1 = 12;
}
protoOf(Companion_12).if = function (tree, node, width, height, letter, line) {
  // Inline function 'kotlin.math.max' call
  var tmp = Math.max(width, 16);
  // Inline function 'kotlin.math.max' call
  var tmp$ret$1 = Math.max(height, 16);
  var painter = new CosmosPainter(tree, tmp, tmp$ret$1, letter, line);
  var scale = painter.vd_1.xe(tree.j9(node));
  draw_0(painter, node, scale);
  return new CosmosPicture(painter.rd_1, painter.sd_1, scale, painter.vd_1, painter.pe(node), painter.wd_1, painter.xd_1, painter.yd_1, painter.zd_1, painter.ae_1);
};
var Companion_instance_12;
function Companion_getInstance_12() {
  return Companion_instance_12;
}
function draw_0($this, node, scale) {
  if ($this.pe(node).p())
    return drawSpace($this, 3, 1714770, 4858944);
  switch (scale.g1_1) {
    case 0:
      drawUniverse($this, node);
      break;
    case 1:
      drawGalaxy($this, node);
      break;
    case 2:
      drawSystem($this, node);
      break;
    case 3:
      drawPlanet($this, node);
      break;
    case 4:
      drawContinent($this, node);
      break;
    case 5:
      drawCountry($this, node);
      break;
    case 6:
      drawCity($this, node);
      break;
    case 7:
      drawNeighbourhood($this, node);
      break;
    case 8:
      drawBuilding($this, node);
      break;
    default:
      drawInside($this, node, scale);
      break;
  }
}
function sam$kotlin_Comparator$0_2(function_0) {
  this.jf_1 = function_0;
}
protoOf(sam$kotlin_Comparator$0_2).l5 = function (a, b) {
  return this.jf_1(a, b);
};
protoOf(sam$kotlin_Comparator$0_2).compare = function (a, b) {
  return this.l5(a, b);
};
protoOf(sam$kotlin_Comparator$0_2).p1 = function () {
  return this.jf_1;
};
protoOf(sam$kotlin_Comparator$0_2).equals = function (other) {
  var tmp;
  if (!(other == null) ? isInterface(other, Comparator) : false) {
    var tmp_0;
    if (!(other == null) ? isInterface(other, FunctionAdapter) : false) {
      tmp_0 = equals(this.p1(), other.p1());
    } else {
      tmp_0 = false;
    }
    tmp = tmp_0;
  } else {
    tmp = false;
  }
  return tmp;
};
protoOf(sam$kotlin_Comparator$0_2).hashCode = function () {
  return hashCode_0(this.p1());
};
function sam$kotlin_Comparator$0_3(function_0) {
  this.kf_1 = function_0;
}
protoOf(sam$kotlin_Comparator$0_3).l5 = function (a, b) {
  return this.kf_1(a, b);
};
protoOf(sam$kotlin_Comparator$0_3).compare = function (a, b) {
  return this.l5(a, b);
};
protoOf(sam$kotlin_Comparator$0_3).p1 = function () {
  return this.kf_1;
};
protoOf(sam$kotlin_Comparator$0_3).equals = function (other) {
  var tmp;
  if (!(other == null) ? isInterface(other, Comparator) : false) {
    var tmp_0;
    if (!(other == null) ? isInterface(other, FunctionAdapter) : false) {
      tmp_0 = equals(this.p1(), other.p1());
    } else {
      tmp_0 = false;
    }
    tmp = tmp_0;
  } else {
    tmp = false;
  }
  return tmp;
};
protoOf(sam$kotlin_Comparator$0_3).hashCode = function () {
  return hashCode_0(this.p1());
};
function CosmosPainter$things$lambda(this$0) {
  return function (a, b) {
    return !equalsLong(this$0.qd_1.d9(a), this$0.qd_1.d9(b)) ? this$0.qd_1.d9(b).o1(this$0.qd_1.d9(a)) : compareTo(a, b);
  };
}
function CosmosPainter$areas$lambda($values) {
  return function (a, b) {
    return !($values.o(a) === $values.o(b)) ? compareTo($values.o(b), $values.o(a)) : compareTo(a, b);
  };
}
function Arrangement_UNIVERSE_getInstance() {
  Arrangement_initEntries();
  return Arrangement_UNIVERSE_instance;
}
function Arrangement_GALAXY_getInstance() {
  Arrangement_initEntries();
  return Arrangement_GALAXY_instance;
}
function Arrangement_SYSTEM_getInstance() {
  Arrangement_initEntries();
  return Arrangement_SYSTEM_instance;
}
function Arrangement_COUNTRY_getInstance() {
  Arrangement_initEntries();
  return Arrangement_COUNTRY_instance;
}
function Arrangement_TOWN_getInstance() {
  Arrangement_initEntries();
  return Arrangement_TOWN_instance;
}
function Arrangement_FLOORS_getInstance() {
  Arrangement_initEntries();
  return Arrangement_FLOORS_instance;
}
function Arrangement_ROOMS_getInstance() {
  Arrangement_initEntries();
  return Arrangement_ROOMS_instance;
}
function CosmosPainter(tree, width, height, letter, line) {
  this.qd_1 = tree;
  this.rd_1 = width;
  this.sd_1 = height;
  this.td_1 = letter;
  this.ud_1 = line;
  this.vd_1 = Companion_instance_13.lf(this.qd_1);
  this.wd_1 = new Int32Array(imul_0(this.rd_1, this.sd_1));
  var tmp = this;
  var tmp_0 = 0;
  var tmp_1 = imul_0(this.rd_1, this.sd_1);
  var tmp_2 = new Int16Array(tmp_1);
  while (tmp_0 < tmp_1) {
    tmp_2[tmp_0] = -1;
    tmp_0 = tmp_0 + 1 | 0;
  }
  tmp.xd_1 = tmp_2;
  var tmp_3 = this;
  var tmp_4 = 0;
  var tmp_5 = imul_0(this.rd_1, this.sd_1);
  var tmp_6 = booleanArray(tmp_5);
  while (tmp_4 < tmp_5) {
    tmp_6[tmp_4] = true;
    tmp_4 = tmp_4 + 1 | 0;
  }
  tmp_3.yd_1 = tmp_6;
  this.zd_1 = ArrayList_init_$Create$();
  this.ae_1 = ArrayList_init_$Create$();
  this.be_1 = HashMap_init_$Create$();
  this.ce_1 = HashMap_init_$Create$();
  this.de_1 = HashMap_init_$Create$();
  this.ee_1 = HashMap_init_$Create$();
  this.fe_1 = HashMap_init_$Create$();
  this.ge_1 = HashMap_init_$Create$();
  this.he_1 = this.rd_1 / 2.0;
  this.ie_1 = this.sd_1 / 2.0;
}
protoOf(CosmosPainter).ab = function (a, b, share) {
  return Pixel_instance.ab(a, b, share);
};
protoOf(CosmosPainter).ma = function (a, b, c) {
  return Pixel_instance.ma(a, b, c);
};
protoOf(CosmosPainter).ze = function (a, b, c, $super) {
  b = b === VOID ? 0 : b;
  c = c === VOID ? 0 : c;
  return $super === VOID ? this.ma(a, b, c) : $super.ma.call(this, a, b, c);
};
protoOf(CosmosPainter).bb = function (x, y, seed) {
  return Pixel_instance.bb(x, y, seed);
};
protoOf(CosmosPainter).ia = function (value, low, high) {
  return Pixel_instance.ia(value, low, high);
};
protoOf(CosmosPainter).me = function (value) {
  // Inline function 'kotlin.math.floor' call
  var x = value + 0.5;
  var tmp$ret$0 = Math.floor(x);
  return numberToInt(tmp$ret$0);
};
protoOf(CosmosPainter).je = function (value) {
  // Inline function 'kotlin.math.floor' call
  var tmp$ret$0 = Math.floor(value);
  return numberToInt(tmp$ret$0);
};
protoOf(CosmosPainter).mf = function (value) {
  // Inline function 'kotlin.math.ceil' call
  var tmp$ret$0 = Math.ceil(value);
  return numberToInt(tmp$ret$0);
};
protoOf(CosmosPainter).ye = function (x, y, color, owner) {
  if (x < 0 || y < 0 || x >= this.rd_1 || y >= this.sd_1)
    return Unit_instance;
  var index = imul_0(y, this.rd_1) + x | 0;
  this.wd_1[index] = color;
  this.yd_1[index] = false;
  if (!(owner == null)) {
    this.xd_1[index] = toShort(owner);
  }
};
protoOf(CosmosPainter).re = function (x, y, color, owner, $super) {
  owner = owner === VOID ? null : owner;
  var tmp;
  if ($super === VOID) {
    this.ye(x, y, color, owner);
    tmp = Unit_instance;
  } else {
    tmp = $super.ye.call(this, x, y, color, owner);
  }
  return tmp;
};
protoOf(CosmosPainter).nf = function (x, y, color, owner) {
  return this.ye(this.me(x), this.me(y), color, owner);
};
protoOf(CosmosPainter).of = function (x, y, color, owner, $super) {
  owner = owner === VOID ? null : owner;
  var tmp;
  if ($super === VOID) {
    this.nf(x, y, color, owner);
    tmp = Unit_instance;
  } else {
    tmp = $super.nf.call(this, x, y, color, owner);
  }
  return tmp;
};
protoOf(CosmosPainter).pf = function (x, y, color, share, owner) {
  if (x < 0 || y < 0 || x >= this.rd_1 || y >= this.sd_1 || !(share > 0))
    return Unit_instance;
  var index = imul_0(y, this.rd_1) + x | 0;
  var tmp = Pixel_instance;
  var tmp_0 = this.wd_1[index];
  // Inline function 'kotlin.math.min' call
  var tmp$ret$0 = Math.min(1.0, share);
  this.wd_1[index] = tmp.ab(tmp_0, color, tmp$ret$0);
  if (share > 0.45) {
    this.yd_1[index] = false;
  }
  if (!(owner == null)) {
    this.xd_1[index] = toShort(owner);
  }
};
protoOf(CosmosPainter).qf = function (x, y, color, share, owner, $super) {
  owner = owner === VOID ? null : owner;
  var tmp;
  if ($super === VOID) {
    this.pf(x, y, color, share, owner);
    tmp = Unit_instance;
  } else {
    tmp = $super.pf.call(this, x, y, color, share, owner);
  }
  return tmp;
};
protoOf(CosmosPainter).rf = function (x, y, color, share, owner) {
  return this.pf(this.me(x), this.me(y), color, share, owner);
};
protoOf(CosmosPainter).sf = function (x, y, color, share, owner, $super) {
  owner = owner === VOID ? null : owner;
  var tmp;
  if ($super === VOID) {
    this.rf(x, y, color, share, owner);
    tmp = Unit_instance;
  } else {
    tmp = $super.rf.call(this, x, y, color, share, owner);
  }
  return tmp;
};
protoOf(CosmosPainter).se = function (x, y, width, height, color, owner) {
  var inductionVariable = y;
  var last = y + height | 0;
  if (inductionVariable < last)
    do {
      var row = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var inductionVariable_0 = x;
      var last_0 = x + width | 0;
      if (inductionVariable_0 < last_0)
        do {
          var column = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          this.ye(column, row, color, owner);
        }
         while (inductionVariable_0 < last_0);
    }
     while (inductionVariable < last);
};
protoOf(CosmosPainter).qe = function (x, y, width, height, color, owner, $super) {
  owner = owner === VOID ? null : owner;
  var tmp;
  if ($super === VOID) {
    this.se(x, y, width, height, color, owner);
    tmp = Unit_instance;
  } else {
    tmp = $super.se.call(this, x, y, width, height, color, owner);
  }
  return tmp;
};
protoOf(CosmosPainter).tf = function (x0, y0, x1, y1, color, share, dash) {
  // Inline function 'kotlin.math.abs' call
  var x = x1 - x0;
  var tmp0 = Math.abs(x);
  // Inline function 'kotlin.math.abs' call
  var x_0 = y1 - y0;
  // Inline function 'kotlin.math.max' call
  var b = Math.abs(x_0);
  var tmp$ret$2 = Math.max(tmp0, b);
  // Inline function 'kotlin.math.max' call
  var b_0 = this.me(tmp$ret$2);
  var steps = Math.max(1, b_0);
  var inductionVariable = 0;
  if (inductionVariable <= steps)
    $l$loop: do {
      var step = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      if (!(dash === 0) && (step % imul_0(dash, 2) | 0) >= dash)
        continue $l$loop;
      var way = step / steps;
      this.sf(x0 + (x1 - x0) * way, y0 + (y1 - y0) * way, color, share);
    }
     while (!(step === steps));
};
protoOf(CosmosPainter).uf = function (x0, y0, x1, y1, color, share, dash, $super) {
  share = share === VOID ? 1.0 : share;
  dash = dash === VOID ? 0 : dash;
  var tmp;
  if ($super === VOID) {
    this.tf(x0, y0, x1, y1, color, share, dash);
    tmp = Unit_instance;
  } else {
    tmp = $super.tf.call(this, x0, y0, x1, y1, color, share, dash);
  }
  return tmp;
};
protoOf(CosmosPainter).pa = function (middle, reach, limit) {
  // Inline function 'kotlin.math.max' call
  var b = this.je(middle - reach);
  var tmp = Math.max(0, b);
  var tmp0 = limit - 1 | 0;
  // Inline function 'kotlin.math.min' call
  var b_0 = this.je(middle + reach);
  var tmp$ret$1 = Math.min(tmp0, b_0);
  return numberRangeToNumber(tmp, tmp$ret$1);
};
protoOf(CosmosPainter).vf = function (circle, owner) {
  var progression = this.pa(circle.cf_1, circle.df_1, this.sd_1);
  var inductionVariable = progression.s_1;
  var last = progression.t_1;
  if (inductionVariable <= last)
    do {
      var y = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var progression_0 = this.pa(circle.bf_1, circle.df_1, this.rd_1);
      var inductionVariable_0 = progression_0.s_1;
      var last_0 = progression_0.t_1;
      if (inductionVariable_0 <= last_0)
        do {
          var x = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var dx = x - circle.bf_1;
          var dy = y - circle.cf_1;
          if (dx * dx + dy * dy <= circle.df_1 * circle.df_1) {
            this.xd_1[imul_0(y, this.rd_1) + x | 0] = toShort(owner);
          }
        }
         while (!(x === last_0));
    }
     while (!(y === last));
};
protoOf(CosmosPainter).ne = function (thing, x, y, innerX, innerY, scaleX, scaleY) {
  this.ae_1.e(new Door(thing, x, y, innerX, innerY, scaleX, scaleY));
};
protoOf(CosmosPainter).wf = function (thing, x, y, innerX, innerY, scaleX, scaleY, $super) {
  scaleY = scaleY === VOID ? scaleX : scaleY;
  var tmp;
  if ($super === VOID) {
    this.ne(thing, x, y, innerX, innerY, scaleX, scaleY);
    tmp = Unit_instance;
  } else {
    tmp = $super.ne.call(this, thing, x, y, innerX, innerY, scaleX, scaleY);
  }
  return tmp;
};
protoOf(CosmosPainter).j9 = function (node) {
  return this.qd_1.j9(node);
};
protoOf(CosmosPainter).oe = function (node) {
  return Pixel_instance.xf(this.qd_1.b9(node) + this.j9(node));
};
protoOf(CosmosPainter).c9 = function (node) {
  // Inline function 'kotlin.let' call
  var it = this.qd_1.c9(node);
  return it < 0 ? node : it;
};
protoOf(CosmosPainter).pe = function (node) {
  // Inline function 'kotlin.collections.getOrPut' call
  var this_0 = this.be_1;
  var value = this_0.d1(node);
  var tmp;
  if (value == null) {
    var tmp$ret$1;
    $l$block: {
      if (!(node === 0) && !this.qd_1.h9(node)) {
        tmp$ret$1 = emptyList();
        break $l$block;
      }
      var tmp_0 = this.qd_1.f9(node);
      var tmp_1 = CosmosPainter$things$lambda(this);
      var children = sortedWith(tmp_0, new sam$kotlin_Comparator$0_2(tmp_1));
      // Inline function 'kotlin.math.max' call
      var a = toNumber(this.qd_1.d9(node));
      var total = Math.max(a, 1.0);
      var depth = this.j9(node) + 1 | 0;
      var tmp$ret$3;
      $l$block_0: {
        // Inline function 'kotlin.collections.indexOfFirst' call
        var index = 0;
        var _iterator__ex2g4s = children.g();
        while (_iterator__ex2g4s.h()) {
          var item = _iterator__ex2g4s.i();
          if (equalsLong(this.qd_1.d9(item), new Long(0, 0))) {
            tmp$ret$3 = index;
            break $l$block_0;
          }
          index = index + 1 | 0;
        }
        tmp$ret$3 = -1;
      }
      // Inline function 'kotlin.let' call
      var it = tmp$ret$3;
      // Inline function 'kotlin.math.min' call
      var a_0 = it < 0 ? children.j() : it;
      var count = Math.min(a_0, 12);
      $l$loop: while (true) {
        var tmp_2;
        if (count > 1) {
          // Inline function 'kotlin.Long.div' call
          var this_1 = this.qd_1.d9(children.o(count - 1 | 0));
          tmp_2 = toNumber(this_1) / total < 8.0E-4;
        } else {
          tmp_2 = false;
        }
        if (!tmp_2) {
          break $l$loop;
        }
        count = count - 1 | 0;
      }
      var tmp0 = take(children, count);
      // Inline function 'kotlin.collections.mapTo' call
      var destination = ArrayList_init_$Create$();
      var _iterator__ex2g4s_0 = tmp0.g();
      while (_iterator__ex2g4s_0.h()) {
        var item_0 = _iterator__ex2g4s_0.i();
        var tmp$ret$10 = new CosmosThing(item_0, emptyList(), this.qd_1.b9(item_0), this.qd_1.d9(item_0), this.qd_1.h9(item_0), Pixel_instance.xf(this.qd_1.b9(item_0) + depth));
        destination.e(tmp$ret$10);
      }
      var things = destination;
      var rest = drop(children, count);
      // Inline function 'kotlin.collections.sumOf' call
      var sum = new Long(0, 0);
      var _iterator__ex2g4s_1 = rest.g();
      while (_iterator__ex2g4s_1.h()) {
        var element = _iterator__ex2g4s_1.i();
        var tmp_3 = sum;
        var tmp$ret$12 = this.qd_1.d9(element);
        sum = add(tmp_3, tmp$ret$12);
      }
      var bytes = sum;
      if (compare(bytes, new Long(0, 0)) > 0) {
        things.e(new CosmosThing(-1, rest, smallerItems(rest.j()), bytes, false, 7));
      }
      tmp$ret$1 = things;
    }
    var answer = tmp$ret$1;
    this_0.p2(node, answer);
    tmp = answer;
  } else {
    tmp = value;
  }
  return tmp;
};
protoOf(CosmosPainter).yf = function (node, parent) {
  var things = this.pe(parent);
  var tmp$ret$0;
  $l$block: {
    // Inline function 'kotlin.collections.indexOfFirst' call
    var index = 0;
    var _iterator__ex2g4s = things.g();
    while (_iterator__ex2g4s.h()) {
      var item = _iterator__ex2g4s.i();
      if (item.fc_1 === node) {
        tmp$ret$0 = index;
        break $l$block;
      }
      index = index + 1 | 0;
    }
    tmp$ret$0 = -1;
  }
  // Inline function 'kotlin.let' call
  var it = tmp$ret$0;
  var tmp;
  if (it < 0) {
    // Inline function 'kotlin.math.max' call
    var b = things.j() - 1 | 0;
    tmp = Math.max(0, b);
  } else {
    tmp = it;
  }
  return tmp;
};
protoOf(CosmosPainter).zf = function (arrangement, node, make) {
  var tmp0_elvis_lhs = this.ce_1.d1(to(arrangement, node));
  var tmp;
  if (tmp0_elvis_lhs == null) {
    // Inline function 'kotlin.also' call
    var this_0 = make();
    var tmp0 = this.ce_1;
    // Inline function 'kotlin.collections.set' call
    var key = to(arrangement, node);
    tmp0.p2(key, this_0);
    tmp = this_0;
  } else {
    tmp = tmp0_elvis_lhs;
  }
  return tmp;
};
protoOf(CosmosPainter).le = function (arrangement, node, make) {
  var tmp0_elvis_lhs = this.de_1.d1(to(arrangement, node));
  var tmp;
  if (tmp0_elvis_lhs == null) {
    // Inline function 'kotlin.also' call
    var this_0 = make();
    var tmp0 = this.de_1;
    // Inline function 'kotlin.collections.set' call
    var key = to(arrangement, node);
    tmp0.p2(key, this_0);
    tmp = this_0;
  } else {
    tmp = tmp0_elvis_lhs;
  }
  return tmp;
};
protoOf(CosmosPainter).ke = function (node, make) {
  var tmp0_elvis_lhs = this.ee_1.d1(node);
  var tmp;
  if (tmp0_elvis_lhs == null) {
    // Inline function 'kotlin.also' call
    var this_0 = make();
    // Inline function 'kotlin.collections.set' call
    this.ee_1.p2(node, this_0);
    tmp = this_0;
  } else {
    tmp = tmp0_elvis_lhs;
  }
  return tmp;
};
protoOf(CosmosPainter).ag = function () {
  return new Area(0.0, 0.0, this.rd_1, this.sd_1);
};
protoOf(CosmosPainter).bg = function (things, box, hole, most, fits) {
  var tmp0_elvis_lhs = firstOrNull(things);
  var tmp;
  if (tmp0_elvis_lhs == null) {
    return emptyList();
  } else {
    tmp = tmp0_elvis_lhs;
  }
  var first = tmp;
  var count = things.j();
  var letters = imul_0(this.ud_1, 2);
  var biggest = toNumber(first.ic_1);
  var left = box.a8_1;
  var top = box.b8_1;
  var right = box.e8();
  var bottom = box.f8();
  var across = box.c8_1;
  var down = box.d8_1;
  var centerX = left + across / 2;
  var centerY = top + down / 2;
  var tmp_0 = 0;
  var tmp_1 = new Float64Array(count);
  while (tmp_0 < count) {
    var tmp_2 = tmp_0;
    // Inline function 'kotlin.math.min' call
    var a = things.o(tmp_2).hc_1.length;
    // Inline function 'kotlin.math.max' call
    var b = Math.min(a, 16);
    var tmp$ret$2 = Math.max(8, b);
    tmp_1[tmp_2] = imul_0(tmp$ret$2, this.td_1) / 2 + 1;
    tmp_0 = tmp_0 + 1 | 0;
  }
  var names = tmp_1;
  var startX = left + across * (hole > 0 || count === 1 ? 0.5 : 0.38);
  var startY = top + (down - letters) * 0.48;
  var spotX = new Float64Array(520);
  var spotY = new Float64Array(520);
  var inductionVariable = 0;
  if (inductionVariable < 520)
    do {
      var step = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var angle = step * 2.39996 + (count + (first.kc_1 % 7 | 0) | 0);
      // Inline function 'kotlin.math.sqrt' call
      var x = step / 520;
      var way = Math.sqrt(x);
      // Inline function 'kotlin.math.cos' call
      spotX[step] = startX + Math.cos(angle) * way * across * 0.62;
      // Inline function 'kotlin.math.sin' call
      spotY[step] = startY + Math.sin(angle) * way * (down - letters) * 0.58;
    }
     while (inductionVariable < 520);
  // Inline function 'kotlin.math.min' call
  var a_0 = across * 0.8;
  var size = Math.min(a_0, down) * most;
  while (size > 1.4) {
    var placed = ArrayList_init_$Create$();
    var inductionVariable_0 = 0;
    if (inductionVariable_0 < count)
      $l$loop: do {
        var index = inductionVariable_0;
        inductionVariable_0 = inductionVariable_0 + 1 | 0;
        var tmp_3 = size;
        // Inline function 'kotlin.Long.div' call
        var this_0 = things.o(index).ic_1;
        // Inline function 'kotlin.math.sqrt' call
        var x_0 = toNumber(this_0) / biggest;
        // Inline function 'kotlin.math.max' call
        var b_0 = tmp_3 * Math.sqrt(x_0);
        var radius = Math.max(2.4, b_0);
        var name = names[index];
        // Inline function 'kotlin.math.min' call
        var b_1 = across / 2 - 1;
        // Inline function 'kotlin.math.max' call
        var b_2 = Math.min(name, b_1);
        var half = Math.max(radius, b_2);
        var tmp0 = until(0, 520);
        var tmp$ret$12;
        $l$block_5: {
          // Inline function 'kotlin.collections.firstOrNull' call
          var inductionVariable_1 = tmp0.s_1;
          var last = tmp0.t_1;
          if (inductionVariable_1 <= last)
            do {
              var element = inductionVariable_1;
              inductionVariable_1 = inductionVariable_1 + 1 | 0;
              var tmp0_0 = element;
              var tmp$ret$13;
              $l$block_2: {
                var x_1 = spotX[tmp0_0];
                var y = spotY[tmp0_0];
                if (x_1 - half < left + 1 || x_1 + half > right - 1 || y - radius < top + 1 || y + radius + letters > bottom) {
                  tmp$ret$13 = false;
                  break $l$block_2;
                }
                if (!(fits == null) && !fits(x_1, y, radius)) {
                  tmp$ret$13 = false;
                  break $l$block_2;
                }
                if (hole > 0) {
                  var dx = x_1 - centerX;
                  var dy = y - centerY;
                  if (dx * dx + dy * dy < (radius + hole) * (radius + hole)) {
                    tmp$ret$13 = false;
                    break $l$block_2;
                  }
                  var tmp_4;
                  var tmp_5;
                  // Inline function 'kotlin.math.abs' call
                  if (Math.abs(dx) < name + hole) {
                    tmp_5 = y + radius < centerY + hole;
                  } else {
                    tmp_5 = false;
                  }
                  if (tmp_5) {
                    tmp_4 = y + radius + letters > centerY - hole;
                  } else {
                    tmp_4 = false;
                  }
                  if (tmp_4) {
                    tmp$ret$13 = false;
                    break $l$block_2;
                  }
                }
                var label = y + radius;
                var tmp0_1 = get_indices_0(placed);
                var tmp$ret$15;
                $l$block_4: {
                  // Inline function 'kotlin.collections.none' call
                  var tmp_6;
                  if (isInterface(tmp0_1, Collection)) {
                    tmp_6 = tmp0_1.p();
                  } else {
                    tmp_6 = false;
                  }
                  if (tmp_6) {
                    tmp$ret$15 = true;
                    break $l$block_4;
                  }
                  var inductionVariable_2 = tmp0_1.s_1;
                  var last_0 = tmp0_1.t_1;
                  if (inductionVariable_2 <= last_0)
                    do {
                      var element_0 = inductionVariable_2;
                      inductionVariable_2 = inductionVariable_2 + 1 | 0;
                      var other = element_0;
                      var circle = placed.o(other);
                      // Inline function 'kotlin.math.abs' call
                      var x_2 = x_1 - circle.bf_1;
                      var dx_0 = Math.abs(x_2);
                      var dy_0 = y - circle.cf_1;
                      var otherLabel = circle.cf_1 + circle.df_1;
                      var tmp_7;
                      var tmp_8;
                      var tmp_9;
                      if (dx_0 * dx_0 + dy_0 * dy_0 < (radius + circle.df_1 + 1.6) * (radius + circle.df_1 + 1.6)) {
                        tmp_9 = true;
                      } else {
                        var tmp_10;
                        if (dx_0 < name + names[other]) {
                          // Inline function 'kotlin.math.abs' call
                          var x_3 = label - otherLabel;
                          tmp_10 = Math.abs(x_3) < letters;
                        } else {
                          tmp_10 = false;
                        }
                        tmp_9 = tmp_10;
                      }
                      if (tmp_9) {
                        tmp_8 = true;
                      } else {
                        tmp_8 = (dx_0 < name + circle.df_1 && label < otherLabel && label + letters > circle.cf_1 - circle.df_1);
                      }
                      if (tmp_8) {
                        tmp_7 = true;
                      } else {
                        tmp_7 = (dx_0 < names[other] + radius && otherLabel < label && otherLabel + letters > y - radius);
                      }
                      if (tmp_7) {
                        tmp$ret$15 = false;
                        break $l$block_4;
                      }
                    }
                     while (!(element_0 === last_0));
                  tmp$ret$15 = true;
                }
                tmp$ret$13 = tmp$ret$15;
              }
              if (tmp$ret$13) {
                tmp$ret$12 = element;
                break $l$block_5;
              }
            }
             while (!(element === last));
          tmp$ret$12 = null;
        }
        var tmp1_elvis_lhs = tmp$ret$12;
        var tmp_11;
        if (tmp1_elvis_lhs == null) {
          break $l$loop;
        } else {
          tmp_11 = tmp1_elvis_lhs;
        }
        var spot = tmp_11;
        placed.e(new Circle(spotX[spot], spotY[spot], radius));
      }
       while (inductionVariable_0 < count);
    if (placed.j() === count)
      return placed;
    size = size * 0.93;
  }
  if (!(fits == null))
    return this.cg(things, box, hole, most);
  var rows = (count + 3 | 0) / 4 | 0;
  // Inline function 'kotlin.collections.List' call
  // Inline function 'kotlin.collections.MutableList' call
  var list = ArrayList_init_$Create$_0(count);
  // Inline function 'kotlin.repeat' call
  var inductionVariable_3 = 0;
  if (inductionVariable_3 < count)
    do {
      var index_0 = inductionVariable_3;
      inductionVariable_3 = inductionVariable_3 + 1 | 0;
      var tmp$ret$23 = new Circle(left + across * ((index_0 % 4 | 0) + 0.5) / 4, top + down * ((index_0 / 4 | 0) + 0.5) / rows, 2.4);
      list.e(tmp$ret$23);
    }
     while (inductionVariable_3 < count);
  return list;
};
protoOf(CosmosPainter).cg = function (things, box, hole, most, fits, $super) {
  hole = hole === VOID ? 0.0 : hole;
  most = most === VOID ? 0.42 : most;
  fits = fits === VOID ? null : fits;
  return $super === VOID ? this.bg(things, box, hole, most, fits) : $super.bg.call(this, things, box, hole, most, fits);
};
protoOf(CosmosPainter).af = function (values, box) {
  var tmp = get_indices_0(values);
  var tmp_0 = CosmosPainter$areas$lambda(values);
  var order = sortedWith(tmp, new sam$kotlin_Comparator$0_3(tmp_0));
  // Inline function 'kotlin.arrayOfNulls' call
  var size = values.j();
  var result = Array(size);
  var tmp_1 = Squarify_instance;
  // Inline function 'kotlin.collections.map' call
  // Inline function 'kotlin.collections.mapTo' call
  var destination = ArrayList_init_$Create$_0(collectionSizeOrDefault(order, 10));
  var _iterator__ex2g4s = order.g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var tmp$ret$3 = values.o(item);
    destination.e(tmp$ret$3);
  }
  // Inline function 'kotlin.collections.forEachIndexed' call
  var index = 0;
  var _iterator__ex2g4s_0 = tmp_1.af(destination, box).g();
  while (_iterator__ex2g4s_0.h()) {
    var item_0 = _iterator__ex2g4s_0.i();
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    var index_0 = checkIndexOverflow(_unary__edvuaz);
    result[order.o(index_0)] = item_0;
  }
  // Inline function 'kotlin.collections.map' call
  // Inline function 'kotlin.collections.mapTo' call
  var destination_0 = ArrayList_init_$Create$_0(result.length);
  var inductionVariable = 0;
  var last = result.length;
  while (inductionVariable < last) {
    var item_1 = result[inductionVariable];
    inductionVariable = inductionVariable + 1 | 0;
    var tmp$ret$8 = ensureNotNull(item_1);
    destination_0.e(tmp$ret$8);
  }
  return destination_0;
};
function smallerItems(count) {
  return count === 1 ? '1 smaller item' : '' + count + ' smaller items';
}
var CosmosScale_UNIVERSE_instance;
var CosmosScale_GALAXY_instance;
var CosmosScale_STAR_SYSTEM_instance;
var CosmosScale_PLANET_instance;
var CosmosScale_CONTINENT_instance;
var CosmosScale_COUNTRY_instance;
var CosmosScale_CITY_instance;
var CosmosScale_NEIGHBOURHOOD_instance;
var CosmosScale_BUILDING_instance;
var CosmosScale_FLOOR_instance;
var CosmosScale_FLAT_instance;
var CosmosScale_ROOM_instance;
function Companion_13() {
}
protoOf(Companion_13).lf = function (tree) {
  var tmp;
  var tmp0 = until(0, tree.x8());
  var tmp$ret$0;
  $l$block_0: {
    // Inline function 'kotlin.collections.any' call
    var tmp_0;
    if (isInterface(tmp0, Collection)) {
      tmp_0 = tmp0.p();
    } else {
      tmp_0 = false;
    }
    if (tmp_0) {
      tmp$ret$0 = false;
      break $l$block_0;
    }
    var inductionVariable = tmp0.s_1;
    var last = tmp0.t_1;
    if (inductionVariable <= last)
      do {
        var element = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        var it = element;
        if (tree.h9(it) && tree.j9(it) >= 5) {
          tmp$ret$0 = true;
          break $l$block_0;
        }
      }
       while (!(element === last));
    tmp$ret$0 = false;
  }
  if (tmp$ret$0) {
    tmp = CosmosScale_UNIVERSE_getInstance();
  } else {
    tmp = CosmosScale_NEIGHBOURHOOD_getInstance();
  }
  return tmp;
};
var Companion_instance_13;
function Companion_getInstance_13() {
  return Companion_instance_13;
}
function values() {
  return [CosmosScale_UNIVERSE_getInstance(), CosmosScale_GALAXY_getInstance(), CosmosScale_STAR_SYSTEM_getInstance(), CosmosScale_PLANET_getInstance(), CosmosScale_CONTINENT_getInstance(), CosmosScale_COUNTRY_getInstance(), CosmosScale_CITY_getInstance(), CosmosScale_NEIGHBOURHOOD_getInstance(), CosmosScale_BUILDING_getInstance(), CosmosScale_FLOOR_getInstance(), CosmosScale_FLAT_getInstance(), CosmosScale_ROOM_getInstance()];
}
function get_entries() {
  if ($ENTRIES == null)
    $ENTRIES = enumEntries(values());
  return $ENTRIES;
}
var CosmosScale_entriesInitialized;
function CosmosScale_initEntries() {
  if (CosmosScale_entriesInitialized)
    return Unit_instance;
  CosmosScale_entriesInitialized = true;
  CosmosScale_UNIVERSE_instance = new CosmosScale('UNIVERSE', 0, 'Universe');
  CosmosScale_GALAXY_instance = new CosmosScale('GALAXY', 1, 'Galaxy');
  CosmosScale_STAR_SYSTEM_instance = new CosmosScale('STAR_SYSTEM', 2, 'Star system');
  CosmosScale_PLANET_instance = new CosmosScale('PLANET', 3, 'Planet');
  CosmosScale_CONTINENT_instance = new CosmosScale('CONTINENT', 4, 'Continent');
  CosmosScale_COUNTRY_instance = new CosmosScale('COUNTRY', 5, 'Country');
  CosmosScale_CITY_instance = new CosmosScale('CITY', 6, 'City');
  CosmosScale_NEIGHBOURHOOD_instance = new CosmosScale('NEIGHBOURHOOD', 7, 'Neighbourhood');
  CosmosScale_BUILDING_instance = new CosmosScale('BUILDING', 8, 'Building');
  CosmosScale_FLOOR_instance = new CosmosScale('FLOOR', 9, 'Floor');
  CosmosScale_FLAT_instance = new CosmosScale('FLAT', 10, 'Flat');
  CosmosScale_ROOM_instance = new CosmosScale('ROOM', 11, 'Room');
}
var $ENTRIES;
function CosmosScale(name, ordinal, title) {
  Enum.call(this, name, ordinal);
  this.we_1 = title;
}
protoOf(CosmosScale).xe = function (steps) {
  var tmp0 = get_entries();
  // Inline function 'kotlin.collections.getOrElse' call
  var index = this.g1_1 + steps | 0;
  var tmp;
  if (0 <= index ? index < tmp0.j() : false) {
    tmp = tmp0.o(index);
  } else {
    tmp = CosmosScale_ROOM_getInstance();
  }
  return tmp;
};
function CosmosThing(node, members, name, bytes, isFolder, seed) {
  this.fc_1 = node;
  this.gc_1 = members;
  this.hc_1 = name;
  this.ic_1 = bytes;
  this.jc_1 = isFolder;
  this.kc_1 = seed;
}
function Tag(thing, x, y, width, isCentered, isOnThing, height, hasPlate, isOneLine, wraps, tick, sizeY) {
  isCentered = isCentered === VOID ? false : isCentered;
  isOnThing = isOnThing === VOID ? false : isOnThing;
  height = height === VOID ? null : height;
  hasPlate = hasPlate === VOID ? false : hasPlate;
  isOneLine = isOneLine === VOID ? false : isOneLine;
  wraps = wraps === VOID ? false : wraps;
  tick = tick === VOID ? null : tick;
  sizeY = sizeY === VOID ? null : sizeY;
  this.dg_1 = thing;
  this.eg_1 = x;
  this.fg_1 = y;
  this.gg_1 = width;
  this.hg_1 = isCentered;
  this.ig_1 = isOnThing;
  this.jg_1 = height;
  this.kg_1 = hasPlate;
  this.lg_1 = isOneLine;
  this.mg_1 = wraps;
  this.ng_1 = tick;
  this.og_1 = sizeY;
}
function Door(thing, x, y, innerX, innerY, scaleX, scaleY) {
  this.pg_1 = thing;
  this.qg_1 = x;
  this.rg_1 = y;
  this.sg_1 = innerX;
  this.tg_1 = innerY;
  this.ug_1 = scaleX;
  this.vg_1 = scaleY;
}
function CosmosPicture(width, height, scale, start, things, colors, owners, backdrop, tags, doors) {
  this.qa_1 = width;
  this.ra_1 = height;
  this.sa_1 = scale;
  this.ta_1 = start;
  this.ua_1 = things;
  this.va_1 = colors;
  this.wa_1 = owners;
  this.xa_1 = backdrop;
  this.ya_1 = tags;
  this.za_1 = doors;
}
protoOf(CosmosPicture).wg = function (node) {
  var tmp0 = this.ua_1;
  var tmp$ret$0;
  $l$block: {
    // Inline function 'kotlin.collections.indexOfFirst' call
    var index = 0;
    var _iterator__ex2g4s = tmp0.g();
    while (_iterator__ex2g4s.h()) {
      var item = _iterator__ex2g4s.i();
      if (item.fc_1 === node) {
        tmp$ret$0 = index;
        break $l$block;
      }
      index = index + 1 | 0;
    }
    tmp$ret$0 = -1;
  }
  var index_0 = tmp$ret$0;
  var tmp0_0 = this.za_1;
  var tmp$ret$2;
  $l$block_0: {
    // Inline function 'kotlin.collections.firstOrNull' call
    var _iterator__ex2g4s_0 = tmp0_0.g();
    while (_iterator__ex2g4s_0.h()) {
      var element = _iterator__ex2g4s_0.i();
      if (element.pg_1 === index_0) {
        tmp$ret$2 = element;
        break $l$block_0;
      }
    }
    tmp$ret$2 = null;
  }
  var tmp0_safe_receiver = tmp$ret$2;
  if (tmp0_safe_receiver == null)
    null;
  else {
    // Inline function 'kotlin.let' call
    return tmp0_safe_receiver;
  }
  var tmp0_1 = this.ya_1;
  var tmp$ret$6;
  $l$block_1: {
    // Inline function 'kotlin.collections.firstOrNull' call
    var _iterator__ex2g4s_1 = tmp0_1.g();
    while (_iterator__ex2g4s_1.h()) {
      var element_0 = _iterator__ex2g4s_1.i();
      if (element_0.dg_1 === (index_0 >= 0 ? index_0 : this.ua_1.j() - 1 | 0)) {
        tmp$ret$6 = element_0;
        break $l$block_1;
      }
    }
    tmp$ret$6 = null;
  }
  var tag = tmp$ret$6;
  var x = this.qa_1 / 2.0;
  var y = this.ra_1 / 2.0;
  var tmp2_elvis_lhs = tag == null ? null : tag.eg_1;
  var tmp = tmp2_elvis_lhs == null ? x : tmp2_elvis_lhs;
  var tmp4_elvis_lhs = tag == null ? null : tag.fg_1;
  return new Door(index_0, tmp, tmp4_elvis_lhs == null ? y : tmp4_elvis_lhs, x, y, 0.07, 0.07);
};
protoOf(CosmosPicture).xg = function (x, y, reach) {
  var inductionVariable = 0;
  if (inductionVariable <= reach)
    do {
      var radius = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var best = -1;
      var least = 2147483647;
      // Inline function 'kotlin.math.max' call
      var b = y - radius | 0;
      var inductionVariable_0 = Math.max(0, b);
      var tmp0 = this.ra_1 - 1 | 0;
      // Inline function 'kotlin.math.min' call
      var b_0 = y + radius | 0;
      var last = Math.min(tmp0, b_0);
      if (inductionVariable_0 <= last)
        do {
          var row = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          // Inline function 'kotlin.math.max' call
          var b_1 = x - radius | 0;
          var inductionVariable_1 = Math.max(0, b_1);
          var tmp0_0 = this.qa_1 - 1 | 0;
          // Inline function 'kotlin.math.min' call
          var b_2 = x + radius | 0;
          var last_0 = Math.min(tmp0_0, b_2);
          if (inductionVariable_1 <= last_0)
            do {
              var column = inductionVariable_1;
              inductionVariable_1 = inductionVariable_1 + 1 | 0;
              var owner = this.wa_1[imul_0(row, this.qa_1) + column | 0];
              var distance = imul_0(column - x | 0, column - x | 0) + imul_0(row - y | 0, row - y | 0) | 0;
              if (owner >= 0 && distance < least) {
                best = owner;
                least = distance;
              }
            }
             while (!(column === last_0));
        }
         while (!(row === last));
      if (best >= 0)
        return best;
    }
     while (!(radius === reach));
  return null;
};
function CosmosScale_UNIVERSE_getInstance() {
  CosmosScale_initEntries();
  return CosmosScale_UNIVERSE_instance;
}
function CosmosScale_GALAXY_getInstance() {
  CosmosScale_initEntries();
  return CosmosScale_GALAXY_instance;
}
function CosmosScale_STAR_SYSTEM_getInstance() {
  CosmosScale_initEntries();
  return CosmosScale_STAR_SYSTEM_instance;
}
function CosmosScale_PLANET_getInstance() {
  CosmosScale_initEntries();
  return CosmosScale_PLANET_instance;
}
function CosmosScale_CONTINENT_getInstance() {
  CosmosScale_initEntries();
  return CosmosScale_CONTINENT_instance;
}
function CosmosScale_COUNTRY_getInstance() {
  CosmosScale_initEntries();
  return CosmosScale_COUNTRY_instance;
}
function CosmosScale_CITY_getInstance() {
  CosmosScale_initEntries();
  return CosmosScale_CITY_instance;
}
function CosmosScale_NEIGHBOURHOOD_getInstance() {
  CosmosScale_initEntries();
  return CosmosScale_NEIGHBOURHOOD_instance;
}
function CosmosScale_BUILDING_getInstance() {
  CosmosScale_initEntries();
  return CosmosScale_BUILDING_instance;
}
function CosmosScale_FLOOR_getInstance() {
  CosmosScale_initEntries();
  return CosmosScale_FLOOR_instance;
}
function CosmosScale_FLAT_getInstance() {
  CosmosScale_initEntries();
  return CosmosScale_FLAT_instance;
}
function CosmosScale_ROOM_getInstance() {
  CosmosScale_initEntries();
  return CosmosScale_ROOM_instance;
}
function get_SUNS() {
  _init_properties_CosmosSpace_kt__dgc0ja();
  return SUNS;
}
var SUNS;
function get_GALAXIES() {
  _init_properties_CosmosSpace_kt__dgc0ja();
  return GALAXIES;
}
var GALAXIES;
function get_CROSS() {
  _init_properties_CosmosSpace_kt__dgc0ja();
  return CROSS;
}
var CROSS;
function sun(seed) {
  _init_properties_CosmosSpace_kt__dgc0ja();
  return get_SUNS()[seed % 6 | 0];
}
function get_galaxyRadius(_this__u8e3s4) {
  _init_properties_CosmosSpace_kt__dgc0ja();
  var tmp0 = _this__u8e3s4.rd_1 * 0.5;
  // Inline function 'kotlin.math.min' call
  var b = _this__u8e3s4.sd_1 * 0.95;
  return Math.min(tmp0, b);
}
function color(_this__u8e3s4, thing) {
  _init_properties_CosmosSpace_kt__dgc0ja();
  return thing.fc_1 < 0 || !(_this__u8e3s4.j9(thing.fc_1) === 1) ? sun(thing.kc_1) : get_GALAXIES()[_this__u8e3s4.yf(thing.fc_1, _this__u8e3s4.c9(thing.fc_1)) % 8 | 0];
}
function drawSpace(_this__u8e3s4, seed, first, second) {
  _init_properties_CosmosSpace_kt__dgc0ja();
  var inductionVariable = 0;
  var last = _this__u8e3s4.sd_1;
  if (inductionVariable < last)
    do {
      var y = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var inductionVariable_0 = 0;
      var last_0 = _this__u8e3s4.rd_1;
      if (inductionVariable_0 < last_0)
        do {
          var x = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var near = _this__u8e3s4.bb(x / 34, y / 26, seed);
          var far = _this__u8e3s4.bb(x / 22 + 9, y / 30, seed + 5 | 0);
          var color = _this__u8e3s4.ab(329229, first, _this__u8e3s4.ia((near - 0.42) * 1.5, 0.0, 0.5));
          color = _this__u8e3s4.ab(color, second, _this__u8e3s4.ia((far - 0.52) * 1.5, 0.0, 0.34));
          if (_this__u8e3s4.ma(x, y, seed) < 0.011) {
            var tmp = color;
            // Inline function 'kotlin.math.pow' call
            var this_0 = _this__u8e3s4.ze(y, x);
            var tmp$ret$0 = Math.pow(this_0, 3);
            color = _this__u8e3s4.ab(tmp, 16777215, 0.1 + tmp$ret$0 * 0.75);
          }
          _this__u8e3s4.wd_1[imul_0(y, _this__u8e3s4.rd_1) + x | 0] = color;
        }
         while (inductionVariable_0 < last_0);
    }
     while (inductionVariable < last);
}
function drawStar(_this__u8e3s4, x, y, radius, color, owner, hasRays) {
  hasRays = hasRays === VOID ? false : hasRays;
  _init_properties_CosmosSpace_kt__dgc0ja();
  var white = 16775920;
  var progression = _this__u8e3s4.pa(y, radius * 2.6, _this__u8e3s4.sd_1);
  var inductionVariable = progression.s_1;
  var last = progression.t_1;
  if (inductionVariable <= last)
    do {
      var row = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var progression_0 = _this__u8e3s4.pa(x, radius * 2.6, _this__u8e3s4.rd_1);
      var inductionVariable_0 = progression_0.s_1;
      var last_0 = progression_0.t_1;
      if (inductionVariable_0 <= last_0)
        do {
          var column = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var tmp0 = column - x;
          // Inline function 'kotlin.math.hypot' call
          var y_0 = row - y;
          var distance = hypot(tmp0, y_0) / radius;
          if (distance < 0.62) {
            _this__u8e3s4.qf(column, row, white, 1.0);
          } else if (distance < 1) {
            _this__u8e3s4.qf(column, row, _this__u8e3s4.ab(white, color, (distance - 0.62) / 0.38), 1.0);
          } else {
            // Inline function 'kotlin.math.pow' call
            var this_0 = _this__u8e3s4.ia(1 - (distance - 1) / 1.6, 0.0, 1.0);
            var tmp$ret$1 = Math.pow(this_0, 2.4);
            _this__u8e3s4.qf(column, row, color, 0.5 * tmp$ret$1);
          }
        }
         while (!(column === last_0));
    }
     while (!(row === last));
  if (!hasRays)
    return Unit_instance;
  var step = 1.0;
  while (step < radius * 2.6) {
    var _iterator__ex2g4s = get_CROSS().g();
    while (_iterator__ex2g4s.h()) {
      var _destruct__k2r9zo = _iterator__ex2g4s.i();
      var dx = _destruct__k2r9zo.i6();
      var dy = _destruct__k2r9zo.j6();
      _this__u8e3s4.sf(x + dx * step, y + dy * step, 16777215, 0.75 * (1 - step / (radius * 2.6)));
    }
    step = step + 1;
  }
}
function drawSpiral(_this__u8e3s4, x, y, radius, color, seed, strength) {
  _init_properties_CosmosSpace_kt__dgc0ja();
  var turn = _this__u8e3s4.ze(seed, 1) * 6.283;
  var tilt = 0.52 + _this__u8e3s4.ze(seed, 2) * 0.3;
  var twist = 2.4 + _this__u8e3s4.ze(seed, 3) * 1.8;
  // Inline function 'kotlin.math.floor' call
  var x_0 = _this__u8e3s4.ze(seed, 6) * 3;
  var arms = 2 + Math.floor(x_0);
  var hasRing = _this__u8e3s4.ze(seed, 4) > 0.72;
  // Inline function 'kotlin.math.cos' call
  var cosine = Math.cos(turn);
  // Inline function 'kotlin.math.sin' call
  var sine = Math.sin(turn);
  var progression = _this__u8e3s4.pa(y, radius, _this__u8e3s4.sd_1);
  var inductionVariable = progression.s_1;
  var last = progression.t_1;
  if (inductionVariable <= last)
    do {
      var row = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var progression_0 = _this__u8e3s4.pa(x, radius, _this__u8e3s4.rd_1);
      var inductionVariable_0 = progression_0.s_1;
      var last_0 = progression_0.t_1;
      if (inductionVariable_0 <= last_0)
        $l$loop: do {
          var column = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var dx = column - x;
          var dy = row - y;
          var u = (dx * cosine + dy * sine) / radius;
          var v = (-dx * sine + dy * cosine) / radius / tilt;
          // Inline function 'kotlin.math.hypot' call
          var distance = hypot(u, v);
          if (!(distance < 1))
            continue $l$loop;
          // Inline function 'kotlin.math.atan2' call
          var tmp = Math.atan2(v, u);
          // Inline function 'kotlin.math.ln' call
          var x_1 = distance + 0.07;
          // Inline function 'kotlin.math.cos' call
          var x_2 = arms * (tmp - twist * Math.log(x_1));
          var wave = 0.5 + 0.5 * Math.cos(x_2);
          // Inline function 'kotlin.math.exp' call
          var x_3 = -distance * distance * 26;
          var tmp_0 = Math.exp(x_3) * 1.2;
          // Inline function 'kotlin.math.exp' call
          var x_4 = -distance * 5;
          var light = tmp_0 + Math.exp(x_4) * 0.4 + 0.09 * (1 - distance);
          light = light + wave * wave * wave * (1 - distance) * 1.05 * _this__u8e3s4.ia(distance * 6, 0.0, 1.0);
          if (hasRing) {
            var tmp_1 = light;
            // Inline function 'kotlin.math.exp' call
            var x_5 = -(distance - 0.68) * (distance - 0.68) * 70;
            light = tmp_1 + Math.exp(x_5) * 0.6;
          }
          light = light * (0.74 + _this__u8e3s4.ma(column, row, seed) * 0.52);
          // Inline function 'kotlin.math.exp' call
          var x_6 = -distance * 6;
          var tmp$ret$10 = Math.exp(x_6);
          _this__u8e3s4.qf(column, row, _this__u8e3s4.ab(color, 16774108, _this__u8e3s4.ia(tmp$ret$10 * 1.5, 0.0, 1.0)), _this__u8e3s4.ia(light, 0.0, 1.0) * strength);
        }
         while (!(column === last_0));
    }
     while (!(row === last));
}
function inGalaxy(_this__u8e3s4, node) {
  _init_properties_CosmosSpace_kt__dgc0ja();
  var tmp = Arrangement_GALAXY_getInstance();
  return _this__u8e3s4.zf(tmp, node, inGalaxy$lambda(_this__u8e3s4, node));
}
function drawUniverse(_this__u8e3s4, node) {
  _init_properties_CosmosSpace_kt__dgc0ja();
  drawSpace(_this__u8e3s4, _this__u8e3s4.oe(node), 1714770, 4858944);
  var tmp = Arrangement_UNIVERSE_getInstance();
  var places = _this__u8e3s4.zf(tmp, node, drawUniverse$lambda(_this__u8e3s4, node));
  // Inline function 'kotlin.collections.forEachIndexed' call
  var index = 0;
  var _iterator__ex2g4s = _this__u8e3s4.pe(node).g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    var index_0 = checkIndexOverflow(_unary__edvuaz);
    var place = places.o(index_0);
    var color_0 = color(_this__u8e3s4, item);
    if (item.jc_1) {
      drawSpiral(_this__u8e3s4, place.bf_1, place.cf_1, place.df_1, color_0, item.kc_1, 1.0);
      var scale = place.df_1 / get_galaxyRadius(_this__u8e3s4);
      var _iterator__ex2g4s_0 = zip(_this__u8e3s4.pe(item.fc_1), inGalaxy(_this__u8e3s4, item.fc_1)).g();
      while (_iterator__ex2g4s_0.h()) {
        var _destruct__k2r9zo = _iterator__ex2g4s_0.i();
        var star = _destruct__k2r9zo.i6();
        var circle = _destruct__k2r9zo.j6();
        var x = place.bf_1 + (circle.bf_1 - _this__u8e3s4.he_1) * scale;
        var y = place.cf_1 + (circle.cf_1 - _this__u8e3s4.ie_1) * scale;
        _this__u8e3s4.sf(x, y, _this__u8e3s4.ab(sun(star.kc_1), 16777215, 0.5), 0.95);
        if (circle.df_1 * scale > 1.6) {
          var _iterator__ex2g4s_1 = get_CROSS().g();
          while (_iterator__ex2g4s_1.h()) {
            var _destruct__k2r9zo_0 = _iterator__ex2g4s_1.i();
            var dx = _destruct__k2r9zo_0.i6();
            var dy = _destruct__k2r9zo_0.j6();
            _this__u8e3s4.sf(x + dx, y + dy, sun(star.kc_1), 0.45);
          }
        }
      }
      _this__u8e3s4.wf(index_0, place.bf_1, place.cf_1, _this__u8e3s4.he_1, _this__u8e3s4.ie_1, scale);
    } else {
      // Inline function 'kotlin.math.max' call
      var b = place.df_1 * 0.36;
      var tmp$ret$2 = Math.max(1.4, b);
      drawStar(_this__u8e3s4, place.bf_1, place.cf_1, tmp$ret$2, color_0, null, true);
    }
    nameBelow(_this__u8e3s4, index_0, place);
  }
}
function nameBelow(_this__u8e3s4, index, place) {
  _init_properties_CosmosSpace_kt__dgc0ja();
  _this__u8e3s4.vf(place, index);
  _this__u8e3s4.zd_1.e(new Tag(index, place.bf_1, place.cf_1 + place.df_1 + 1, place.df_1 * 2, true));
}
function inSystem(_this__u8e3s4, node) {
  _init_properties_CosmosSpace_kt__dgc0ja();
  var tmp = Arrangement_SYSTEM_getInstance();
  return _this__u8e3s4.zf(tmp, node, inSystem$lambda(_this__u8e3s4, node));
}
function drawOrbits(_this__u8e3s4, x, y, scale, sunSeed, node, owner) {
  _init_properties_CosmosSpace_kt__dgc0ja();
  var things = _this__u8e3s4.pe(node);
  var places = inSystem(_this__u8e3s4, node);
  var _iterator__ex2g4s = places.g();
  while (_iterator__ex2g4s.h()) {
    var place = _iterator__ex2g4s.i();
    var dx = (place.bf_1 - _this__u8e3s4.he_1) * scale;
    var dy = (place.cf_1 - _this__u8e3s4.ie_1) * scale;
    // Inline function 'kotlin.math.hypot' call
    var y_0 = dy / 0.5;
    var reach = hypot(dx, y_0);
    var steps = _this__u8e3s4.mf(reach * 7);
    var inductionVariable = 0;
    if (inductionVariable < steps)
      $l$loop: do {
        var step = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        if (scale >= 0.5 && (step % 3 | 0) === 0)
          continue $l$loop;
        var angle = step / steps * 6.283;
        // Inline function 'kotlin.math.cos' call
        var tmp = x + Math.cos(angle) * reach;
        // Inline function 'kotlin.math.sin' call
        var tmp$ret$2 = Math.sin(angle);
        _this__u8e3s4.sf(tmp, y + tmp$ret$2 * reach * 0.5, 12570866, 0.17);
      }
       while (inductionVariable < steps);
  }
  // Inline function 'kotlin.math.max' call
  var b = _this__u8e3s4.sd_1 * 0.075 * scale * (scale < 0.5 ? 1.5 : 1.0);
  var tmp$ret$3 = Math.max(1.0, b);
  drawStar(_this__u8e3s4, x, y, tmp$ret$3, sun(sunSeed), owner);
  // Inline function 'kotlin.collections.forEachIndexed' call
  var index = 0;
  var _iterator__ex2g4s_0 = things.g();
  while (_iterator__ex2g4s_0.h()) {
    var item = _iterator__ex2g4s_0.i();
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    var index_0 = checkIndexOverflow(_unary__edvuaz);
    var px = x + (places.o(index_0).bf_1 - _this__u8e3s4.he_1) * scale;
    var py = y + (places.o(index_0).cf_1 - _this__u8e3s4.ie_1) * scale;
    var radius = places.o(index_0).df_1 * scale;
    if (radius < 1.3) {
      var size = radius < 0.75 ? 1 : 2;
      var inductionVariable_0 = 0;
      if (inductionVariable_0 < size)
        do {
          var a = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var inductionVariable_1 = 0;
          if (inductionVariable_1 < size)
            do {
              var b_0 = inductionVariable_1;
              inductionVariable_1 = inductionVariable_1 + 1 | 0;
              _this__u8e3s4.of(px + a, py + b_0, item.jc_1 ? Companion_getInstance_16().hh(item.kc_1).ch_1 : 10987952);
            }
             while (inductionVariable_1 < size);
        }
         while (inductionVariable_0 < size);
    } else if (item.jc_1) {
      drawGlobe(_this__u8e3s4, px, py, radius, item.fc_1, owner == null ? index_0 : owner);
    } else {
      drawMoon(_this__u8e3s4, px, py, radius, item.kc_1, owner == null ? index_0 : owner);
    }
  }
}
function drawGalaxy(_this__u8e3s4, node) {
  _init_properties_CosmosSpace_kt__dgc0ja();
  var seed = _this__u8e3s4.oe(node);
  drawSpace(_this__u8e3s4, seed, 1582666, 4008524);
  var color = _this__u8e3s4.j9(node) === 1 ? get_GALAXIES()[_this__u8e3s4.yf(node, _this__u8e3s4.c9(node)) % 8 | 0] : sun(seed);
  drawSpiral(_this__u8e3s4, _this__u8e3s4.he_1, _this__u8e3s4.ie_1, get_galaxyRadius(_this__u8e3s4), color, seed, 0.42);
  fill(_this__u8e3s4.yd_1, true);
  var places = inGalaxy(_this__u8e3s4, node);
  // Inline function 'kotlin.collections.forEachIndexed' call
  var index = 0;
  var _iterator__ex2g4s = _this__u8e3s4.pe(node).g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    var index_0 = checkIndexOverflow(_unary__edvuaz);
    var place = places.o(index_0);
    if (item.jc_1) {
      var scale = place.df_1 * 2 / _this__u8e3s4.rd_1;
      drawOrbits(_this__u8e3s4, place.bf_1, place.cf_1, scale, item.kc_1, item.fc_1, index_0);
      _this__u8e3s4.wf(index_0, place.bf_1, place.cf_1, _this__u8e3s4.he_1, _this__u8e3s4.ie_1, scale);
    } else {
      // Inline function 'kotlin.math.max' call
      var b = place.df_1 * 0.38;
      var tmp$ret$2 = Math.max(1.2, b);
      drawStar(_this__u8e3s4, place.bf_1, place.cf_1, tmp$ret$2, sun(item.kc_1), index_0, true);
    }
    nameBelow(_this__u8e3s4, index_0, place);
  }
}
function drawSystem(_this__u8e3s4, node) {
  _init_properties_CosmosSpace_kt__dgc0ja();
  var seed = _this__u8e3s4.oe(node);
  drawSpace(_this__u8e3s4, seed, 1451335, 3811908);
  drawOrbits(_this__u8e3s4, _this__u8e3s4.he_1, _this__u8e3s4.ie_1, 1.0, seed, node, null);
  var places = inSystem(_this__u8e3s4, node);
  // Inline function 'kotlin.collections.forEachIndexed' call
  var index = 0;
  var _iterator__ex2g4s = _this__u8e3s4.pe(node).g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    var index_0 = checkIndexOverflow(_unary__edvuaz);
    nameBelow(_this__u8e3s4, index_0, places.o(index_0));
    if (item.jc_1) {
      _this__u8e3s4.wf(index_0, places.o(index_0).bf_1, places.o(index_0).cf_1, _this__u8e3s4.he_1, _this__u8e3s4.ie_1, places.o(index_0).df_1 / get_globeRadius(_this__u8e3s4));
    }
  }
}
function drawMoon(_this__u8e3s4, x, y, radius, seed, owner) {
  _init_properties_CosmosSpace_kt__dgc0ja();
  var progression = _this__u8e3s4.pa(y, radius, _this__u8e3s4.sd_1);
  var inductionVariable = progression.s_1;
  var last = progression.t_1;
  if (inductionVariable <= last)
    do {
      var row = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var progression_0 = _this__u8e3s4.pa(x, radius, _this__u8e3s4.rd_1);
      var inductionVariable_0 = progression_0.s_1;
      var last_0 = progression_0.t_1;
      if (inductionVariable_0 <= last_0)
        $l$loop: do {
          var column = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var nx = (column - x) / radius;
          var ny = (row - y) / radius;
          var square = nx * nx + ny * ny;
          if (!(square <= 1))
            continue $l$loop;
          // Inline function 'kotlin.math.sqrt' call
          var x_0 = 1 - square;
          var up = Math.sqrt(x_0);
          var color = _this__u8e3s4.ab(10132644, 7040374, _this__u8e3s4.ia((_this__u8e3s4.bb(nx * 2.4 + 5, ny * 2.4, seed) - 0.4) * 3, 0.0, 1.0));
          if (_this__u8e3s4.bb(nx * 5, ny * 5, seed + 3 | 0) < 0.36)
            color = _this__u8e3s4.ab(color, 4145480, 0.6);
          var light = _this__u8e3s4.ia(0.2 + (-nx * 0.6 - ny * 0.4 + up * 0.6) * 0.95, 0.07, 1.1);
          var tmp = color;
          // Inline function 'kotlin.math.min' call
          var tmp$ret$1 = Math.min(1.0, light);
          _this__u8e3s4.pf(column, row, _this__u8e3s4.ab(263435, tmp, tmp$ret$1), square > 0.9 ? 0.8 : 1.0, owner);
        }
         while (!(column === last_0));
    }
     while (!(row === last));
}
function inGalaxy$lambda($this_inGalaxy, $node) {
  return function () {
    return $this_inGalaxy.cg($this_inGalaxy.pe($node), $this_inGalaxy.ag(), $this_inGalaxy.sd_1 * 0.07);
  };
}
function drawUniverse$lambda($this_drawUniverse, $node) {
  return function () {
    return $this_drawUniverse.cg($this_drawUniverse.pe($node), $this_drawUniverse.ag());
  };
}
function inSystem$lambda($this_inSystem, $node) {
  return function () {
    return $this_inSystem.cg($this_inSystem.pe($node), $this_inSystem.ag(), $this_inSystem.sd_1 * (0.075 + 0.125), 0.25);
  };
}
var properties_initialized_CosmosSpace_kt_e8rnh0;
function _init_properties_CosmosSpace_kt__dgc0ja() {
  if (!properties_initialized_CosmosSpace_kt_e8rnh0) {
    properties_initialized_CosmosSpace_kt_e8rnh0 = true;
    // Inline function 'kotlin.intArrayOf' call
    SUNS = new Int32Array([16765562, 16773577, 16754018, 10473727, 16743772, 14280959]);
    // Inline function 'kotlin.intArrayOf' call
    GALAXIES = new Int32Array([5941759, 16756832, 6282210, 16743838, 16768090, 12687615, 9888902, 12174032]);
    CROSS = listOf_0([to(1.0, 0.0), to(-1.0, 0.0), to(0.0, 1.0), to(0.0, -1.0)]);
  }
}
function Spot(x, y) {
  this.ka_1 = x;
  this.la_1 = y;
}
function Companion_14() {
  this.ih_1 = -1;
}
var Companion_instance_14;
function Companion_getInstance_14() {
  return Companion_instance_14;
}
function CosmosStage(pixels, width, height) {
  this.ea_1 = pixels;
  this.fa_1 = width;
  this.ga_1 = height;
  var tmp = this;
  var tmp0 = this.ga_1;
  // Inline function 'kotlin.math.min' call
  var b = this.fa_1;
  tmp.ha_1 = Math.min(tmp0, b) / 100.0;
}
protoOf(CosmosStage).ma = function (a, b, c) {
  return Pixel_instance.ma(a, b, c);
};
protoOf(CosmosStage).ja = function (a, b, c, $super) {
  b = b === VOID ? 0 : b;
  c = c === VOID ? 0 : c;
  return $super === VOID ? this.ma(a, b, c) : $super.ma.call(this, a, b, c);
};
protoOf(CosmosStage).na = function (from, to, value) {
  return Pixel_instance.na(from, to, value);
};
protoOf(CosmosStage).ab = function (a, b, share) {
  return Pixel_instance.ab(a, b, share);
};
protoOf(CosmosStage).ib = function (x, y, color, share) {
  if (x < 0 || y < 0 || x >= this.fa_1 || y >= this.ga_1 || !(share > 0))
    return Unit_instance;
  var index = imul_0(y, this.fa_1) + x | 0;
  this.ea_1[index] = share >= 1 ? color : Pixel_instance.ab(this.ea_1[index], color, share);
};
protoOf(CosmosStage).cb = function (x, y, color, share, $super) {
  share = share === VOID ? 1.0 : share;
  var tmp;
  if ($super === VOID) {
    this.ib(x, y, color, share);
    tmp = Unit_instance;
  } else {
    tmp = $super.ib.call(this, x, y, color, share);
  }
  return tmp;
};
protoOf(CosmosStage).pa = function (low, high, limit) {
  if (!isFinite(low) || !isFinite(high))
    return Companion_getInstance_7().q_1;
  var tmp = Pixel_instance;
  // Inline function 'kotlin.math.ceil' call
  var x = low - 0.5;
  var tmp$ret$0 = Math.ceil(x);
  var tmp_0 = numberToInt(tmp.ia(tmp$ret$0, 0.0, limit));
  var tmp_1 = Pixel_instance;
  // Inline function 'kotlin.math.floor' call
  var x_0 = high - 0.5;
  var tmp$ret$1 = Math.floor(x_0);
  return until(tmp_0, numberToInt(tmp_1.ia(tmp$ret$1 + 1, 0.0, limit)));
};
protoOf(CosmosStage).ac = function (x0, y0, x1, y1, color, share) {
  var progression = this.pa(y0, y1, this.ga_1);
  var inductionVariable = progression.s_1;
  var last = progression.t_1;
  if (inductionVariable <= last)
    do {
      var y = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var progression_0 = this.pa(x0, x1, this.fa_1);
      var inductionVariable_0 = progression_0.s_1;
      var last_0 = progression_0.t_1;
      if (inductionVariable_0 <= last_0)
        do {
          var x = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          this.ib(x, y, color, share);
        }
         while (!(x === last_0));
    }
     while (!(y === last));
};
protoOf(CosmosStage).bc = function (x0, y0, x1, y1, color, share, $super) {
  share = share === VOID ? 1.0 : share;
  var tmp;
  if ($super === VOID) {
    this.ac(x0, y0, x1, y1, color, share);
    tmp = Unit_instance;
  } else {
    tmp = $super.ac.call(this, x0, y0, x1, y1, color, share);
  }
  return tmp;
};
protoOf(CosmosStage).nb = function (x, y, radius, color, share) {
  if (radius < 0.75) {
    // Inline function 'kotlin.math.floor' call
    var tmp$ret$0 = Math.floor(x);
    var tmp = numberToInt(tmp$ret$0);
    // Inline function 'kotlin.math.floor' call
    var tmp$ret$1 = Math.floor(y);
    var tmp_0 = numberToInt(tmp$ret$1);
    // Inline function 'kotlin.math.min' call
    var b = radius / 0.75;
    var tmp$ret$2 = Math.min(1.0, b);
    return this.ib(tmp, tmp_0, color, share * tmp$ret$2);
  }
  var progression = this.pa(y - radius, y + radius, this.ga_1);
  var inductionVariable = progression.s_1;
  var last = progression.t_1;
  if (inductionVariable <= last)
    do {
      var row = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var down = row + 0.5 - y;
      // Inline function 'kotlin.math.max' call
      var b_0 = radius * radius - down * down;
      // Inline function 'kotlin.math.sqrt' call
      var x_0 = Math.max(0.0, b_0);
      var half = Math.sqrt(x_0);
      var progression_0 = this.pa(x - half, x + half, this.fa_1);
      var inductionVariable_0 = progression_0.s_1;
      var last_0 = progression_0.t_1;
      if (inductionVariable_0 <= last_0)
        do {
          var column = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          this.ib(column, row, color, share);
        }
         while (!(column === last_0));
    }
     while (!(row === last));
};
protoOf(CosmosStage).kb = function (x, y, radius, color, share, $super) {
  share = share === VOID ? 1.0 : share;
  var tmp;
  if ($super === VOID) {
    this.nb(x, y, radius, color, share);
    tmp = Unit_instance;
  } else {
    tmp = $super.nb.call(this, x, y, radius, color, share);
  }
  return tmp;
};
protoOf(CosmosStage).db = function (x, y, radius, color, strength) {
  if (!(strength > 0) || !(radius > 0))
    return Unit_instance;
  var progression = this.pa(y - radius, y + radius, this.ga_1);
  var inductionVariable = progression.s_1;
  var last = progression.t_1;
  if (inductionVariable <= last)
    do {
      var row = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var progression_0 = this.pa(x - radius, x + radius, this.fa_1);
      var inductionVariable_0 = progression_0.s_1;
      var last_0 = progression_0.t_1;
      if (inductionVariable_0 <= last_0)
        do {
          var column = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var tmp0 = column + 0.5 - x;
          // Inline function 'kotlin.math.hypot' call
          var y_0 = row + 0.5 - y;
          var away = hypot(tmp0, y_0) / radius;
          if (away < 1) {
            // Inline function 'kotlin.math.min' call
            var b = strength * (1 - away) * (1 - away);
            var tmp$ret$1 = Math.min(1.0, b);
            this.ib(column, row, color, tmp$ret$1);
          }
        }
         while (!(column === last_0));
    }
     while (!(row === last));
};
protoOf(CosmosStage).jb = function (a, b, from, color, share, to) {
  var dx = b.ka_1 - a.ka_1;
  var dy = b.la_1 - a.la_1;
  var square = dx * dx + dy * dy;
  // Inline function 'kotlin.math.max' call
  // Inline function 'kotlin.math.max' call
  var a_0 = Math.max(from, to);
  var most = Math.max(a_0, 0.5);
  if (!(square > 0))
    return this.nb(a.ka_1, a.la_1, from, color, share);
  var tmp0 = a.la_1;
  // Inline function 'kotlin.math.min' call
  var b_0 = b.la_1;
  var tmp = Math.min(tmp0, b_0) - most;
  var tmp0_0 = a.la_1;
  // Inline function 'kotlin.math.max' call
  var b_1 = b.la_1;
  var tmp$ret$3 = Math.max(tmp0_0, b_1);
  var progression = this.pa(tmp, tmp$ret$3 + most, this.ga_1);
  var inductionVariable = progression.s_1;
  var last = progression.t_1;
  if (inductionVariable <= last)
    do {
      var row = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var y = row + 0.5 - a.la_1;
      var tmp0_1 = a.ka_1;
      // Inline function 'kotlin.math.min' call
      var b_2 = b.ka_1;
      var low = Math.min(tmp0_1, b_2) - most;
      var tmp0_2 = a.ka_1;
      // Inline function 'kotlin.math.max' call
      var b_3 = b.ka_1;
      var high = Math.max(tmp0_2, b_3) + most;
      // Inline function 'kotlin.math.abs' call
      if (Math.abs(dy) > 1.0E-6) {
        var one = a.ka_1 + Pixel_instance.ia((y - most * 1.5) / dy, 0.0, 1.0) * dx;
        var other = a.ka_1 + Pixel_instance.ia((y + most * 1.5) / dy, 0.0, 1.0) * dx;
        // Inline function 'kotlin.math.abs' call
        var x = dx / dy;
        var reach = most * (1 + Math.abs(x));
        var tmp0_3 = low;
        // Inline function 'kotlin.math.min' call
        // Inline function 'kotlin.math.max' call
        var b_4 = Math.min(one, other) - reach;
        low = Math.max(tmp0_3, b_4);
        var tmp0_4 = high;
        // Inline function 'kotlin.math.max' call
        // Inline function 'kotlin.math.min' call
        var b_5 = Math.max(one, other) + reach;
        high = Math.min(tmp0_4, b_5);
      }
      var progression_0 = this.pa(low, high, this.fa_1);
      var inductionVariable_0 = progression_0.s_1;
      var last_0 = progression_0.t_1;
      if (inductionVariable_0 <= last_0)
        do {
          var column = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var x_0 = column + 0.5 - a.ka_1;
          var way = Pixel_instance.ia((x_0 * dx + y * dy) / square, 0.0, 1.0);
          // Inline function 'kotlin.math.max' call
          var b_6 = from + (to - from) * way;
          var radius = Math.max(0.5, b_6);
          var u = x_0 - way * dx;
          var v = y - way * dy;
          if (u * u + v * v <= radius * radius) {
            this.ib(column, row, color, share);
          }
        }
         while (!(column === last_0));
    }
     while (!(row === last));
};
protoOf(CosmosStage).eb = function (a, b, from, color, share, to, $super) {
  share = share === VOID ? 1.0 : share;
  to = to === VOID ? from : to;
  var tmp;
  if ($super === VOID) {
    this.jb(a, b, from, color, share, to);
    tmp = Unit_instance;
  } else {
    tmp = $super.jb.call(this, a, b, from, color, share, to);
  }
  return tmp;
};
protoOf(CosmosStage).mb = function (points, color, share) {
  // Inline function 'kotlin.collections.minOf' call
  var iterator = points.g();
  if (!iterator.h())
    throw NoSuchElementException_init_$Create$();
  var minValue = iterator.i().la_1;
  while (iterator.h()) {
    var v = iterator.i().la_1;
    // Inline function 'kotlin.comparisons.minOf' call
    var a = minValue;
    minValue = Math.min(a, v);
  }
  var tmp = minValue;
  // Inline function 'kotlin.collections.maxOf' call
  var iterator_0 = points.g();
  if (!iterator_0.h())
    throw NoSuchElementException_init_$Create$();
  var maxValue = iterator_0.i().la_1;
  while (iterator_0.h()) {
    var v_0 = iterator_0.i().la_1;
    // Inline function 'kotlin.comparisons.maxOf' call
    var a_0 = maxValue;
    maxValue = Math.max(a_0, v_0);
  }
  var tmp$ret$4 = maxValue;
  var progression = this.pa(tmp, tmp$ret$4, this.ga_1);
  var inductionVariable = progression.s_1;
  var last = progression.t_1;
  if (inductionVariable <= last)
    do {
      var row = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var y = row + 0.5;
      var cuts = ArrayList_init_$Create$();
      var inductionVariable_0 = 0;
      var last_0 = points.j() - 1 | 0;
      if (inductionVariable_0 <= last_0)
        do {
          var index = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var a_1 = points.o(index);
          var b = points.o((index + 1 | 0) % points.j() | 0);
          if (!(a_1.la_1 <= y === b.la_1 <= y)) {
            cuts.e(a_1.ka_1 + (y - a_1.la_1) / (b.la_1 - a_1.la_1) * (b.ka_1 - a_1.ka_1));
          }
        }
         while (inductionVariable_0 <= last_0);
      sort(cuts);
      var progression_0 = step(until(0, cuts.j() - 1 | 0), 2);
      var inductionVariable_1 = progression_0.s_1;
      var last_1 = progression_0.t_1;
      var step_0 = progression_0.u_1;
      if (step_0 > 0 && inductionVariable_1 <= last_1 || (step_0 < 0 && last_1 <= inductionVariable_1))
        do {
          var pair = inductionVariable_1;
          inductionVariable_1 = inductionVariable_1 + step_0 | 0;
          var progression_1 = this.pa(cuts.o(pair), cuts.o(pair + 1 | 0), this.fa_1);
          var inductionVariable_2 = progression_1.s_1;
          var last_2 = progression_1.t_1;
          if (inductionVariable_2 <= last_2)
            do {
              var column = inductionVariable_2;
              inductionVariable_2 = inductionVariable_2 + 1 | 0;
              this.ib(column, row, color, share);
            }
             while (!(column === last_2));
        }
         while (!(pair === last_1));
    }
     while (!(row === last));
};
protoOf(CosmosStage).fb = function (points, color, share, $super) {
  share = share === VOID ? 1.0 : share;
  var tmp;
  if ($super === VOID) {
    this.mb(points, color, share);
    tmp = Unit_instance;
  } else {
    tmp = $super.mb.call(this, points, color, share);
  }
  return tmp;
};
protoOf(CosmosStage).lb = function (color, share) {
  if (share > 0) {
    var inductionVariable = 0;
    var last = this.ea_1.length - 1 | 0;
    if (inductionVariable <= last)
      do {
        var index = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        this.ea_1[index] = Pixel_instance.ab(this.ea_1[index], color, share);
      }
       while (inductionVariable <= last);
  }
};
protoOf(CosmosStage).ed = function (target, time, picture) {
  var tmp;
  switch (target.u9_1.g1_1) {
    case 0:
      press(this, target, time, picture);
      tmp = Unit_instance;
      break;
    case 1:
      movers(this, target, time, picture);
      tmp = Unit_instance;
      break;
    case 2:
      wreckers(this, target, time, picture);
      tmp = Unit_instance;
      break;
    case 3:
      laser(this, target, time, picture);
      tmp = Unit_instance;
      break;
    case 4:
      fleet(this, target, time, picture);
      tmp = Unit_instance;
      break;
    case 5:
      machineMoon(this, target, time, picture);
      tmp = Unit_instance;
      break;
    case 6:
      visitor(this, target, time, picture);
      tmp = Unit_instance;
      break;
    case 7:
      cat(this, target, time, picture);
      tmp = Unit_instance;
      break;
    default:
      noWhenBranchMatchedException();
      break;
  }
  return tmp;
};
protoOf(CosmosStage).cc = function (x, y, reach, share, color, seed, count) {
  if (!(share > 0) || share >= 1)
    return Unit_instance;
  var inductionVariable = 0;
  if (inductionVariable < count)
    do {
      var index = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var side = this.ma(seed, index, 1) * 2 - 1;
      var lift = this.ma(seed, index, 2);
      var size = reach * (0.16 + this.ma(seed, index, 3) * 0.24) * (0.4 + share);
      var tone = this.ab(color, (index % 2 | 0) === 0 ? 16777215 : 0, this.ma(seed, index, 4) * 0.22);
      var tmp = x + side * reach * (0.35 + share * 0.9);
      var tmp_0 = y - lift * reach * share * 0.9 - size * 0.3;
      var tmp_1 = 0.75 * (1 - share);
      // Inline function 'kotlin.math.min' call
      var b = share * 8;
      var tmp$ret$0 = Math.min(1.0, b);
      this.nb(tmp, tmp_0, size, tone, tmp_1 * tmp$ret$0);
    }
     while (inductionVariable < count);
};
protoOf(CosmosStage).jh = function (x, y, speed, time, colors, seed, count, gravity, floor, life) {
  if (!(time > 0) || time >= life)
    return Unit_instance;
  var inductionVariable = 0;
  if (inductionVariable < count)
    do {
      var index = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var angle = this.ma(seed, index, 5) * 2 * 3.141592653589793;
      var fast = speed * (0.35 + this.ma(seed, index, 6));
      // Inline function 'kotlin.math.sin' call
      var down = y + Math.sin(angle) * fast * time - (gravity > 0 ? fast * 0.6 * time : 0.0) + gravity * speed * 1.9 * time * time;
      var size = this.ha_1 * (0.4 + this.ma(seed, index, 7) * 0.9) * (gravity > 0 ? 1.0 : 1 - time / life);
      // Inline function 'kotlin.math.cos' call
      var tmp = x + Math.cos(angle) * fast * time;
      // Inline function 'kotlin.math.min' call
      var tmp$ret$2 = Math.min(down, floor);
      this.nb(tmp, tmp$ret$2, size, colors[index % colors.length | 0], 1 - this.na(life * 0.7, life, time));
    }
     while (inductionVariable < count);
};
protoOf(CosmosStage).dc = function (x, y, speed, time, colors, seed, count, gravity, floor, life, $super) {
  count = count === VOID ? 14 : count;
  gravity = gravity === VOID ? 1.0 : gravity;
  floor = floor === VOID ? Infinity : floor;
  life = life === VOID ? 1.1 : life;
  var tmp;
  if ($super === VOID) {
    this.jh(x, y, speed, time, colors, seed, count, gravity, floor, life);
    tmp = Unit_instance;
  } else {
    tmp = $super.jh.call(this, x, y, speed, time, colors, seed, count, gravity, floor, life);
  }
  return tmp;
};
protoOf(CosmosStage).oa = function (x, y, radius, time, color, seed) {
  if (!(time > 0) || time >= 1.5)
    return Unit_instance;
  // Inline function 'kotlin.math.min' call
  var b = time / 1.4;
  // Inline function 'kotlin.math.pow' call
  var this_0 = 1 - Math.min(1.0, b);
  var grown = 1 - Math.pow(this_0, 3);
  var tmp = radius * (1.2 + grown * 3);
  // Inline function 'kotlin.math.min' call
  var b_0 = time * 2;
  var tmp$ret$2 = Math.min(1.0, b_0);
  this.db(x, y, tmp, this.ab(16777215, color, tmp$ret$2), 1.6 * (1 - this.na(0.1, 1.2, time)));
  // Inline function 'kotlin.math.max' call
  var b_1 = radius * 12;
  var tmp$ret$3 = Math.max(24.0, b_1);
  var steps = numberToInt(tmp$ret$3);
  var inductionVariable = 0;
  if (inductionVariable < steps)
    do {
      var step = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var angle = step / steps * 2 * 3.141592653589793;
      var reach = radius * (0.6 + grown * 3.2);
      // Inline function 'kotlin.math.cos' call
      var tmp_0 = x + Math.cos(angle) * reach;
      // Inline function 'kotlin.math.sin' call
      var tmp_1 = y + Math.sin(angle) * reach * 0.42;
      // Inline function 'kotlin.math.max' call
      var b_2 = this.ha_1 * 0.5 * (1 - grown);
      var tmp$ret$6 = Math.max(0.5, b_2);
      this.nb(tmp_0, tmp_1, tmp$ret$6, this.ab(16777215, color, 0.4), 0.9 * (1 - this.na(0.5, 1.4, time)));
    }
     while (inductionVariable < steps);
  var tmp_2 = radius * 2.4;
  // Inline function 'kotlin.intArrayOf' call
  var tmp$ret$7 = new Int32Array([16777215, color, this.ab(color, 4198408, 0.5)]);
  this.dc(x, y, tmp_2, time, tmp$ret$7, seed, 46, 0.0, VOID, 1.5);
};
function get_DESIGNS() {
  _init_properties_CosmosTown_kt__3nbcn0();
  return DESIGNS;
}
var DESIGNS;
function get_SMALL_ROOFS() {
  _init_properties_CosmosTown_kt__3nbcn0();
  return SMALL_ROOFS;
}
var SMALL_ROOFS;
function get_TALL_ROOFS() {
  _init_properties_CosmosTown_kt__3nbcn0();
  return TALL_ROOFS;
}
var TALL_ROOFS;
function get_SMALL_BASES() {
  _init_properties_CosmosTown_kt__3nbcn0();
  return SMALL_BASES;
}
var SMALL_BASES;
function get_TALL_BASES() {
  _init_properties_CosmosTown_kt__3nbcn0();
  return TALL_BASES;
}
var TALL_BASES;
function get_WALLS() {
  _init_properties_CosmosTown_kt__3nbcn0();
  return WALLS;
}
var WALLS;
function get_GLOW() {
  _init_properties_CosmosTown_kt__3nbcn0();
  return GLOW;
}
var GLOW;
function get_DUSK() {
  _init_properties_CosmosTown_kt__3nbcn0();
  return DUSK;
}
var DUSK;
function get_LEAVES() {
  _init_properties_CosmosTown_kt__3nbcn0();
  return LEAVES;
}
var LEAVES;
function get_TILES() {
  _init_properties_CosmosTown_kt__3nbcn0();
  return TILES;
}
var TILES;
function get_SIGNS() {
  _init_properties_CosmosTown_kt__3nbcn0();
  return SIGNS;
}
var SIGNS;
function get_AWNINGS() {
  _init_properties_CosmosTown_kt__3nbcn0();
  return AWNINGS;
}
var AWNINGS;
var Kind_VIDEO_instance;
var Kind_IMAGE_instance;
var Kind_ARCHIVE_instance;
var Kind_AUDIO_instance;
var Kind_DATA_instance;
var Kind_TEXT_instance;
var Kind_CODE_instance;
var Kind_OTHER_instance;
function Companion_15() {
}
protoOf(Companion_15).te = function (name) {
  // Inline function 'kotlin.text.lowercase' call
  // Inline function 'kotlin.js.asDynamic' call
  var tmp$ret$0 = name.toLowerCase();
  var tmp0 = split(tmp$ret$0, charArrayOf([_Char___init__impl__6a9atx(46)]));
  var tmp$ret$2;
  $l$block: {
    // Inline function 'kotlin.collections.lastOrNull' call
    var iterator = tmp0.k(tmp0.j());
    while (iterator.g2()) {
      var element = iterator.h2();
      // Inline function 'kotlin.text.isNotEmpty' call
      if (charSequenceLength(element) > 0) {
        tmp$ret$2 = element;
        break $l$block;
      }
    }
    tmp$ret$2 = null;
  }
  var tmp0_elvis_lhs = tmp$ret$2;
  switch (tmp0_elvis_lhs == null ? '' : tmp0_elvis_lhs) {
    case 'mov':
    case 'mp4':
    case 'mkv':
    case 'avi':
    case 'm4v':
    case 'fcpbundle':
    case 'webm':
    case '3gp':
      return Kind_VIDEO_getInstance();
    case 'photoslibrary':
    case 'png':
    case 'jpg':
    case 'jpeg':
    case 'heic':
    case 'gif':
    case 'raw':
    case 'psd':
    case 'tiff':
    case 'webp':
    case 'dng':
      return Kind_IMAGE_getInstance();
    case 'zip':
    case 'xip':
    case 'dmg':
    case 'iso':
    case 'gz':
    case 'tar':
    case 'tgz':
    case 'pkg':
    case '7z':
    case 'rar':
    case 'xz':
    case 'ipsw':
    case 'apk':
    case 'apks':
    case 'xapk':
    case 'obb':
      return Kind_ARCHIVE_getInstance();
    case 'mp3':
    case 'wav':
    case 'aif':
    case 'aiff':
    case 'flac':
    case 'm4a':
    case 'logicx':
    case 'band':
    case 'opus':
    case 'ogg':
      return Kind_AUDIO_getInstance();
    case 'db':
    case 'sqlite':
    case 'sqlite3':
    case 'vpk':
    case 'bin':
    case 'dat':
    case 'img':
    case 'data':
    case 'pack':
    case 'safetensors':
    case 'gguf':
      return Kind_DATA_getInstance();
    case 'pdf':
    case 'doc':
    case 'docx':
    case 'txt':
    case 'md':
    case 'pages':
    case 'key':
    case 'numbers':
    case 'xls':
    case 'xlsx':
      return Kind_TEXT_getInstance();
    case 'app':
    case 'exe':
    case 'dylib':
    case 'so':
    case 'a':
    case 'o':
    case 'js':
    case 'node':
    case 'wasm':
      return Kind_CODE_getInstance();
    default:
      return Kind_OTHER_getInstance();
  }
};
var Companion_instance_15;
function Companion_getInstance_15() {
  return Companion_instance_15;
}
var Kind_entriesInitialized;
function Kind_initEntries() {
  if (Kind_entriesInitialized)
    return Unit_instance;
  Kind_entriesInitialized = true;
  Kind_VIDEO_instance = new Kind('VIDEO', 0);
  Kind_IMAGE_instance = new Kind('IMAGE', 1);
  Kind_ARCHIVE_instance = new Kind('ARCHIVE', 2);
  Kind_AUDIO_instance = new Kind('AUDIO', 3);
  Kind_DATA_instance = new Kind('DATA', 4);
  Kind_TEXT_instance = new Kind('TEXT', 5);
  Kind_CODE_instance = new Kind('CODE', 6);
  Kind_OTHER_instance = new Kind('OTHER', 7);
}
function Kind(name, ordinal) {
  Enum.call(this, name, ordinal);
}
var Roof_GABLE_instance;
var Roof_HIP_instance;
var Roof_FLAT_instance;
var Roof_MAST_instance;
var Roof_TANK_instance;
var Roof_STEPS_instance;
var Roof_GARDEN_instance;
var Roof_SPIRE_instance;
var Roof_HELIPAD_instance;
var Roof_SIGN_instance;
var Roof_DOME_instance;
var Roof_ARCH_instance;
var Roof_TANKS_instance;
var Roof_entriesInitialized;
function Roof_initEntries() {
  if (Roof_entriesInitialized)
    return Unit_instance;
  Roof_entriesInitialized = true;
  Roof_GABLE_instance = new Roof('GABLE', 0);
  Roof_HIP_instance = new Roof('HIP', 1);
  Roof_FLAT_instance = new Roof('FLAT', 2);
  Roof_MAST_instance = new Roof('MAST', 3);
  Roof_TANK_instance = new Roof('TANK', 4);
  Roof_STEPS_instance = new Roof('STEPS', 5);
  Roof_GARDEN_instance = new Roof('GARDEN', 6);
  Roof_SPIRE_instance = new Roof('SPIRE', 7);
  Roof_HELIPAD_instance = new Roof('HELIPAD', 8);
  Roof_SIGN_instance = new Roof('SIGN', 9);
  Roof_DOME_instance = new Roof('DOME', 10);
  Roof_ARCH_instance = new Roof('ARCH', 11);
  Roof_TANKS_instance = new Roof('TANKS', 12);
}
function Roof(name, ordinal) {
  Enum.call(this, name, ordinal);
}
var Base_DOOR_instance;
var Base_SHOP_instance;
var Base_ARCADE_instance;
var Base_GLASS_instance;
var Base_MARQUEE_instance;
var Base_COLUMNS_instance;
var Base_GATE_instance;
var Base_entriesInitialized;
function Base_initEntries() {
  if (Base_entriesInitialized)
    return Unit_instance;
  Base_entriesInitialized = true;
  Base_DOOR_instance = new Base('DOOR', 0);
  Base_SHOP_instance = new Base('SHOP', 1);
  Base_ARCADE_instance = new Base('ARCADE', 2);
  Base_GLASS_instance = new Base('GLASS', 3);
  Base_MARQUEE_instance = new Base('MARQUEE', 4);
  Base_COLUMNS_instance = new Base('COLUMNS', 5);
  Base_GATE_instance = new Base('GATE', 6);
}
function Base(name, ordinal) {
  Enum.call(this, name, ordinal);
}
function Design(roof, windows, base, wall) {
  this.kh_1 = roof;
  this.lh_1 = windows;
  this.mh_1 = base;
  this.nh_1 = wall;
}
function wall(seed) {
  _init_properties_CosmosTown_kt__3nbcn0();
  return get_WALLS()[seed % 10 | 0];
}
function drawDusk(_this__u8e3s4, ground, seed, hasMoon) {
  hasMoon = hasMoon === VOID ? true : hasMoon;
  _init_properties_CosmosTown_kt__3nbcn0();
  var high = ground;
  var inductionVariable = 0;
  if (inductionVariable < ground)
    do {
      var y = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var tmp = Pixel_instance;
      var tmp_0 = get_DUSK();
      // Inline function 'kotlin.math.pow' call
      var this_0 = y / high;
      var tmp$ret$0 = Math.pow(this_0, 1.35);
      var sky = tmp.oh(tmp_0, tmp$ret$0);
      var inductionVariable_0 = 0;
      var last = _this__u8e3s4.rd_1;
      if (inductionVariable_0 < last)
        do {
          var x = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var isStar = y < high * 0.7 && _this__u8e3s4.ma(x, y, seed) < 0.009;
          _this__u8e3s4.wd_1[imul_0(y, _this__u8e3s4.rd_1) + x | 0] = isStar ? _this__u8e3s4.ab(sky, 16777215, 0.2 + _this__u8e3s4.ze(y, x) * 0.6) : sky;
        }
         while (inductionVariable_0 < last);
    }
     while (inductionVariable < ground);
  var x_0 = 0;
  var index = 0;
  while (x_0 < _this__u8e3s4.rd_1) {
    var across = 4 + _this__u8e3s4.je(_this__u8e3s4.ma(index, 91, seed) * 9) | 0;
    // Inline function 'kotlin.math.pow' call
    var this_1 = _this__u8e3s4.ma(index, 17, seed);
    var tmp$ret$1 = Math.pow(this_1, 2.0);
    var up = _this__u8e3s4.me(high * (0.08 + tmp$ret$1 * 0.36));
    var tmp_1 = Pixel_instance;
    var tmp_2 = get_DUSK();
    // Inline function 'kotlin.math.pow' call
    var this_2 = 1 - up / high;
    var tmp$ret$2 = Math.pow(this_2, 1.35);
    var color = _this__u8e3s4.ab(1319483, tmp_1.oh(tmp_2, tmp$ret$2), 0.2);
    var inductionVariable_1 = x_0;
    var tmp0 = _this__u8e3s4.rd_1;
    // Inline function 'kotlin.math.min' call
    var b = x_0 + across | 0;
    var last_0 = Math.min(tmp0, b);
    if (inductionVariable_1 < last_0)
      do {
        var a = inductionVariable_1;
        inductionVariable_1 = inductionVariable_1 + 1 | 0;
        // Inline function 'kotlin.math.max' call
        var b_0 = ground - up | 0;
        var inductionVariable_2 = Math.max(0, b_0);
        if (inductionVariable_2 < ground)
          do {
            var b_1 = inductionVariable_2;
            inductionVariable_2 = inductionVariable_2 + 1 | 0;
            var isLit = (b_1 % 4 | 0) === 0 && a > x_0 && a < ((x_0 + across | 0) - 1 | 0) && _this__u8e3s4.ma(a, b_1, seed) < 0.13;
            _this__u8e3s4.wd_1[imul_0(b_1, _this__u8e3s4.rd_1) + a | 0] = isLit ? 6249036 : color;
          }
           while (inductionVariable_2 < ground);
      }
       while (inductionVariable_1 < last_0);
    x_0 = x_0 + (across + (_this__u8e3s4.ma(index, 5, seed) < 0.25 ? 2 : 0) | 0) | 0;
    index = index + 1 | 0;
  }
  if (hasMoon) {
    // Inline function 'kotlin.math.max' call
    var b_2 = high * 0.12;
    var radius = Math.max(4.0, b_2);
    var moonX = _this__u8e3s4.rd_1 - radius * 2.2;
    var moonY = radius * 1.9;
    var progression = _this__u8e3s4.pa(moonY, radius, ground);
    var inductionVariable_3 = progression.s_1;
    var last_1 = progression.t_1;
    if (inductionVariable_3 <= last_1)
      do {
        var y_0 = inductionVariable_3;
        inductionVariable_3 = inductionVariable_3 + 1 | 0;
        var progression_0 = _this__u8e3s4.pa(moonX, radius, _this__u8e3s4.rd_1);
        var inductionVariable_4 = progression_0.s_1;
        var last_2 = progression_0.t_1;
        if (inductionVariable_4 <= last_2)
          $l$loop: do {
            var column = inductionVariable_4;
            inductionVariable_4 = inductionVariable_4 + 1 | 0;
            var tmp0_0 = column - moonX;
            // Inline function 'kotlin.math.hypot' call
            var y_1 = y_0 - moonY;
            var distance = hypot(tmp0_0, y_1) / radius;
            if (!(distance <= 1))
              continue $l$loop;
            var face = _this__u8e3s4.ab(16771512, 14204294, _this__u8e3s4.ia((_this__u8e3s4.bb(column / 4, y_0 / 4, seed) - 0.45) * 3, 0.0, 1.0));
            _this__u8e3s4.wd_1[imul_0(y_0, _this__u8e3s4.rd_1) + column | 0] = _this__u8e3s4.ab(_this__u8e3s4.wd_1[imul_0(y_0, _this__u8e3s4.rd_1) + column | 0], face, distance > 0.9 ? 0.6 : 1.0);
          }
           while (!(column === last_2));
      }
       while (!(y_0 === last_1));
  }
  var inductionVariable_5 = ground;
  var last_3 = _this__u8e3s4.sd_1;
  if (inductionVariable_5 < last_3)
    do {
      var y_2 = inductionVariable_5;
      inductionVariable_5 = inductionVariable_5 + 1 | 0;
      var inductionVariable_6 = 0;
      var last_4 = _this__u8e3s4.rd_1;
      if (inductionVariable_6 < last_4)
        do {
          var column_0 = inductionVariable_6;
          inductionVariable_6 = inductionVariable_6 + 1 | 0;
          _this__u8e3s4.wd_1[imul_0(y_2, _this__u8e3s4.rd_1) + column_0 | 0] = y_2 === ground ? 5991044 : y_2 === (ground + 1 | 0) ? 2305861 : 791588;
        }
         while (inductionVariable_6 < last_4);
    }
     while (inductionVariable_5 < last_3);
}
function drawTree(_this__u8e3s4, x, ground, seed) {
  _init_properties_CosmosTown_kt__3nbcn0();
  var high = 2 + _this__u8e3s4.je(_this__u8e3s4.ze(seed, x) * 3) | 0;
  var color = get_LEAVES()[_this__u8e3s4.je(_this__u8e3s4.ze(x, seed) * 3)];
  _this__u8e3s4.re(x, ground - 1 | 0, 5915699);
  var inductionVariable = 0;
  if (inductionVariable < high)
    do {
      var y = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var inductionVariable_0 = -1;
      if (inductionVariable_0 <= 1)
        do {
          var a = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          if (y < (high - 1 | 0) || a === 0) {
            _this__u8e3s4.re(x + a | 0, (ground - 2 | 0) - y | 0, a === 1 ? _this__u8e3s4.ab(color, 0, 0.25) : color);
          }
        }
         while (inductionVariable_0 <= 1);
    }
     while (inductionVariable < high);
}
function drawLamp(_this__u8e3s4, x, ground) {
  _init_properties_CosmosTown_kt__3nbcn0();
  var inductionVariable = 1;
  if (inductionVariable <= 5)
    do {
      var y = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      _this__u8e3s4.re(x, ground - y | 0, 4608618);
    }
     while (inductionVariable <= 5);
  _this__u8e3s4.re(x + 1 | 0, ground - 5 | 0, 16769696);
  _this__u8e3s4.qf(x + 1 | 0, ground - 4 | 0, 16769696, 0.35);
  _this__u8e3s4.qf(x + 2 | 0, ground - 4 | 0, 16769696, 0.18);
  _this__u8e3s4.qf(x, ground - 4 | 0, 16769696, 0.18);
}
function drawCar(_this__u8e3s4, x, ground, color) {
  _init_properties_CosmosTown_kt__3nbcn0();
  _this__u8e3s4.qe(x, ground - 2 | 0, 5, 1, color);
  _this__u8e3s4.qe(x + 1 | 0, ground - 3 | 0, 3, 1, _this__u8e3s4.ab(color, 12574975, 0.5));
  _this__u8e3s4.re(x + 1 | 0, ground - 1 | 0, 1053464);
  _this__u8e3s4.re(x + 3 | 0, ground - 1 | 0, 1053464);
  _this__u8e3s4.re(x + 5 | 0, ground - 2 | 0, 16771504);
}
function drawHouse(_this__u8e3s4, x, across, ground, up, seed, owner, kind, wall_0, floors) {
  kind = kind === VOID ? null : kind;
  wall_0 = wall_0 === VOID ? null : wall_0;
  floors = floors === VOID ? emptyList() : floors;
  _init_properties_CosmosTown_kt__3nbcn0();
  var isSmall = up < 13 && across > 5;
  var tmp;
  if (kind == null) {
    tmp = null;
  } else {
    // Inline function 'kotlin.let' call
    tmp = get_DESIGNS().d1(kind);
  }
  var own = tmp;
  var design = own == null ? new Design(isSmall ? get_SMALL_ROOFS()[_this__u8e3s4.je(_this__u8e3s4.ze(seed, 21) * 4)] : get_TALL_ROOFS()[_this__u8e3s4.je(_this__u8e3s4.ze(seed, 21) * 8)], _this__u8e3s4.je(_this__u8e3s4.ze(seed, 3) * 6), isSmall ? get_SMALL_BASES()[_this__u8e3s4.je(_this__u8e3s4.ze(seed, 9) * 3)] : get_TALL_BASES()[_this__u8e3s4.je(_this__u8e3s4.ze(seed, 9) * 5)], wall(seed)) : own;
  var paint = wall_0 == null ? design.nh_1 : wall_0;
  var end = x + across | 0;
  var top = ground - up | 0;
  var side = across > 13 ? 2 : across > 5 ? 1 : 0;
  var dark = _this__u8e3s4.ab(paint, 330260, 0.4);
  var ink = _this__u8e3s4.ab(paint, 330260, 0.45);
  var bright = _this__u8e3s4.ab(paint, 16777215, 0.25);
  var isGabled = design.kh_1.equals(Roof_GABLE_getInstance()) || design.kh_1.equals(Roof_HIP_getInstance());
  var slope = 0;
  if (isGabled && across > 5 && up > 6) {
    var tmp0 = _this__u8e3s4.je(up * 0.45);
    // Inline function 'kotlin.math.min' call
    var b = _this__u8e3s4.mf(across / 2.6);
    slope = Math.min(tmp0, b);
  }
  if ((design.kh_1.equals(Roof_DOME_getInstance()) || design.kh_1.equals(Roof_ARCH_getInstance())) && up > 7) {
    var tmp0_0 = _this__u8e3s4.je(up * 0.4);
    // Inline function 'kotlin.math.min' call
    var b_0 = _this__u8e3s4.mf(across / 3.2);
    slope = Math.min(tmp0_0, b_0);
  }
  var front = top + slope | 0;
  var high = ground - front | 0;
  var inductionVariable = 0;
  // Inline function 'kotlin.math.max' call
  var last = Math.max(high, 0);
  if (inductionVariable < last)
    do {
      var row = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var inductionVariable_0 = 0;
      if (inductionVariable_0 < across)
        do {
          var a = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var color = a >= (across - side | 0) ? dark : paint;
          if (row === 0) {
            color = _this__u8e3s4.ab(color, 16777215, 0.2);
          } else if (a > 0 && a < ((across - side | 0) - (across > 4 ? 1 : 0) | 0) && row < (high - 3 | 0)) {
            var isGlass;
            var chance;
            switch (design.lh_1) {
              case 0:
                isGlass = ((a % 2 | 0) === 1 && (row % 3 | 0) === 1);
                chance = _this__u8e3s4.ze(seed + a | 0, row);
                break;
              case 1:
                isGlass = (!((a % 3 | 0) === 0) && !((row % 4 | 0) === 0) && !((row % 4 | 0) === 3));
                chance = _this__u8e3s4.ze(seed + (a / 3 | 0) | 0, row >> 2);
                break;
              case 2:
                isGlass = ((a % 2 | 0) === 1 && !((row % 6 | 0) === 0));
                chance = _this__u8e3s4.ze(seed + a | 0, row / 6 | 0);
                break;
              case 3:
                isGlass = (!((a % 5 | 0) === 0) && ((row % 4 | 0) === 1 || ((row % 4 | 0) === 2 && across > 12)));
                chance = _this__u8e3s4.ze(seed + (a / 5 | 0) | 0, row >> 2);
                break;
              case 4:
                isGlass = (!((a % 4 | 0) === 0) && ((row % 7 | 0) === 2 || (row % 7 | 0) === 3));
                chance = _this__u8e3s4.ze(seed + (a >> 2) | 0, row / 7 | 0);
                break;
              case 5:
                isGlass = ((row % 5 | 0) === 2 && (a % 3 | 0) === 1);
                chance = _this__u8e3s4.ze(seed + a | 0, row) * 0.8;
                break;
              default:
                isGlass = ((row % 8 | 0) === 3 && (a % 4 | 0) > 1);
                chance = _this__u8e3s4.ze((seed + a | 0) >> 2, row) * 1.2;
                break;
            }
            if (isGlass)
              color = chance < 0.46 ? get_GLOW()[_this__u8e3s4.je(chance * 97) % 3 | 0] : ink;
            else if (design.lh_1 === 1 && (row % 4 | 0) === 3 && across > 8 && !((a % 3 | 0) === 0))
              color = bright;
          }
          // Inline function 'kotlin.collections.isNotEmpty' call
          if (!floors.p()) {
            var here = drawHouse$storey(floors, ((high - row | 0) - 0.5) / high);
            if ((here % 2 | 0) === 1)
              color = _this__u8e3s4.ab(color, 725794, 0.24);
            if (high > 7 && row > 0 && !(drawHouse$storey(floors, ((high - row | 0) + 0.5) / high) === here))
              color = _this__u8e3s4.ab(paint, 16777215, 0.34);
          }
          _this__u8e3s4.ye(x + a | 0, front + row | 0, color, owner);
        }
         while (inductionVariable_0 < across);
    }
     while (inductionVariable < last);
  var inductionVariable_1 = 0;
  var last_0 = slope;
  if (inductionVariable_1 < last_0)
    do {
      var row_0 = inductionVariable_1;
      inductionVariable_1 = inductionVariable_1 + 1 | 0;
      var way = (row_0 + 1 | 0) / slope;
      var tmp_0;
      if (isGabled) {
        tmp_0 = design.kh_1.equals(Roof_HIP_getInstance()) ? 0.45 + 0.55 * way : way;
      } else {
        // Inline function 'kotlin.math.sqrt' call
        var x_0 = 1 - (1 - way) * (1 - way);
        tmp_0 = Math.sqrt(x_0);
      }
      var half = tmp_0;
      // Inline function 'kotlin.math.max' call
      var b_1 = _this__u8e3s4.me(across / 2 * half);
      var reach = Math.max(1, b_1);
      var center = x + (across - 1 | 0) / 2;
      var color_0 = isGabled && own == null ? get_TILES()[seed % 4 | 0] : _this__u8e3s4.ab(paint, 16777215, isGabled ? 0.12 : 0.1);
      var inductionVariable_2 = _this__u8e3s4.mf(center - reach);
      var last_1 = _this__u8e3s4.je(center + reach);
      if (inductionVariable_2 <= last_1)
        do {
          var a_0 = inductionVariable_2;
          inductionVariable_2 = inductionVariable_2 + 1 | 0;
          if (a_0 >= x && a_0 < end) {
            _this__u8e3s4.ye(a_0, top + row_0 | 0, a_0 > center + reach * 0.45 ? _this__u8e3s4.ab(color_0, 330260, 0.35) : row_0 === 0 ? _this__u8e3s4.ab(color_0, 16777215, 0.25) : color_0, owner);
          }
        }
         while (!(a_0 === last_1));
    }
     while (inductionVariable_1 < last_0);
  drawRoof(_this__u8e3s4, design.kh_1, x, across, top, up, seed, paint, side);
  drawBase(_this__u8e3s4, design.mh_1, x, across, ground, up, seed, paint, side, owner);
}
function drawRoof(_this__u8e3s4, roof, x, across, top, up, seed, wall, side) {
  _init_properties_CosmosTown_kt__3nbcn0();
  var center = x + (across / 2 | 0) | 0;
  var end = x + across | 0;
  var dark = _this__u8e3s4.ab(wall, 330260, 0.4);
  var ink = _this__u8e3s4.ab(wall, 330260, 0.45);
  var bright = _this__u8e3s4.ab(wall, 16777215, 0.25);
  switch (roof.g1_1) {
    case 3:
      if (across > 4) {
        // Inline function 'kotlin.math.min' call
        var b = 3 + up / 6;
        var tmp$ret$0 = Math.min(7.0, b);
        var high = _this__u8e3s4.je(tmp$ret$0);
        var inductionVariable = 1;
        if (inductionVariable <= high)
          do {
            var y = inductionVariable;
            inductionVariable = inductionVariable + 1 | 0;
            _this__u8e3s4.re(center, top - y | 0, _this__u8e3s4.ab(wall, 16777215, 0.3));
          }
           while (!(y === high));
        _this__u8e3s4.re(center, (top - high | 0) - 1 | 0, 16738901);
      }

      break;
    case 7:
      if (across > 4) {
        var inductionVariable_0 = 1;
        if (inductionVariable_0 <= 6)
          do {
            var y_0 = inductionVariable_0;
            inductionVariable_0 = inductionVariable_0 + 1 | 0;
            var reach = _this__u8e3s4.je((6 - y_0 | 0) / 2.4);
            var inductionVariable_1 = -reach | 0;
            if (inductionVariable_1 <= reach)
              do {
                var a = inductionVariable_1;
                inductionVariable_1 = inductionVariable_1 + 1 | 0;
                _this__u8e3s4.re(center + a | 0, top - y_0 | 0, a > 0 ? dark : bright);
              }
               while (!(a === reach));
          }
           while (inductionVariable_0 <= 6);
      }

      break;
    case 4:
      if (across > 6) {
        _this__u8e3s4.qe(x + 2 | 0, top - 4 | 0, 4, 3, 8018500);
        _this__u8e3s4.qe(x + 3 | 0, top - 5 | 0, 2, 1, 5915702);
        _this__u8e3s4.re(x + 2 | 0, top - 1 | 0, ink);
        _this__u8e3s4.re(x + 5 | 0, top - 1 | 0, ink);
      }

      break;
    case 5:
      if (across > 7) {
        _this__u8e3s4.qe(x + 2 | 0, top - 2 | 0, (across - 4 | 0) - side | 0, 2, _this__u8e3s4.ab(wall, 16777215, 0.08));
        var tmp = x + 4 | 0;
        var tmp_0 = top - 4 | 0;
        // Inline function 'kotlin.math.max' call
        var b_0 = (across - 8 | 0) - side | 0;
        var tmp$ret$1 = Math.max(1, b_0);
        _this__u8e3s4.qe(tmp, tmp_0, tmp$ret$1, 2, wall);
      }

      break;
    case 6:
      var progression = step(until(1, across - 1 | 0), 3);
      var inductionVariable_2 = progression.s_1;
      var last = progression.t_1;
      var step_0 = progression.u_1;
      if (step_0 > 0 && inductionVariable_2 <= last || (step_0 < 0 && last <= inductionVariable_2))
        do {
          var a_0 = inductionVariable_2;
          inductionVariable_2 = inductionVariable_2 + step_0 | 0;
          drawTree(_this__u8e3s4, x + a_0 | 0, top, seed);
        }
         while (!(a_0 === last));
      break;
    case 8:
      if (across > 8) {
        _this__u8e3s4.qe(x + 2 | 0, top - 1 | 0, across - 4 | 0, 1, 9279400);
        _this__u8e3s4.re(x + 2 | 0, top - 2 | 0, 16738901);
        _this__u8e3s4.re((x + across | 0) - 3 | 0, top - 2 | 0, 16738901);
      }

      break;
    case 9:
      if (across > 5) {
        _this__u8e3s4.qe(x + 1 | 0, top - 4 | 0, across - 3 | 0, 3, 1774624);
        var inductionVariable_3 = 0;
        var last_0 = across - 3 | 0;
        if (inductionVariable_3 < last_0)
          do {
            var a_1 = inductionVariable_3;
            inductionVariable_3 = inductionVariable_3 + 1 | 0;
            if (_this__u8e3s4.ze(seed, a_1) < 0.8) {
              _this__u8e3s4.re((x + 1 | 0) + a_1 | 0, top - 3 | 0, get_SIGNS()[seed % 3 | 0]);
            }
          }
           while (inductionVariable_3 < last_0);
        _this__u8e3s4.re(x + 2 | 0, top - 1 | 0, ink);
        _this__u8e3s4.re((x + across | 0) - 3 | 0, top - 1 | 0, ink);
      }

      break;
    case 12:
      if (across > 6) {
        var progression_0 = step(until(x + 1 | 0, end - 4 | 0), 5);
        var inductionVariable_4 = progression_0.s_1;
        var last_1 = progression_0.t_1;
        var step_1 = progression_0.u_1;
        if (step_1 > 0 && inductionVariable_4 <= last_1 || (step_1 < 0 && last_1 <= inductionVariable_4))
          do {
            var a_2 = inductionVariable_4;
            inductionVariable_4 = inductionVariable_4 + step_1 | 0;
            _this__u8e3s4.qe(a_2, top - 5 | 0, 4, 5, 10135220);
            _this__u8e3s4.qe(a_2 + 3 | 0, top - 5 | 0, 1, 5, 6253434);
            _this__u8e3s4.qe(a_2 + 1 | 0, top - 6 | 0, 2, 1, 12174544);
          }
           while (!(a_2 === last_1));
      }

      break;
    case 10:
      if (across > 5) {
        _this__u8e3s4.re(center, top - 1 | 0, bright);
        _this__u8e3s4.re(center, top - 2 | 0, bright);
      }

      break;
    default:
      break;
  }
}
function drawBase(_this__u8e3s4, base, x, across, ground, up, seed, wall, side, owner) {
  _init_properties_CosmosTown_kt__3nbcn0();
  var center = x + (across / 2 | 0) | 0;
  var ink = _this__u8e3s4.ab(wall, 330260, 0.45);
  var bright = _this__u8e3s4.ab(wall, 16777215, 0.25);
  var y = ground - 3 | 0;
  var door = 2759702;
  if (up <= 7 || across <= 4) {
    if (across > 3) {
      _this__u8e3s4.ye(center, ground - 1 | 0, door, owner);
    }
    return Unit_instance;
  }
  // Inline function 'kotlin.math.max' call
  var b = (across - side | 0) - 1 | 0;
  var tmp$ret$0 = Math.max(1, b);
  var front = until(1, tmp$ret$0);
  switch (base.g1_1) {
    case 1:
      var inductionVariable = front.s_1;
      var last = front.t_1;
      if (inductionVariable <= last)
        do {
          var a = inductionVariable;
          inductionVariable = inductionVariable + 1 | 0;
          _this__u8e3s4.ye(x + a | 0, y - 1 | 0, (a % 2 | 0) === 1 ? 15262420 : get_AWNINGS()[seed % 3 | 0], owner);
          _this__u8e3s4.ye(x + a | 0, y, 16769696, owner);
          _this__u8e3s4.ye(x + a | 0, y + 1 | 0, 16769696, owner);
        }
         while (!(a === last));
      break;
    case 5:
      var inductionVariable_0 = front.s_1;
      var last_0 = front.t_1;
      if (inductionVariable_0 <= last_0)
        do {
          var a_0 = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var inductionVariable_1 = -1;
          if (inductionVariable_1 < 3)
            do {
              var row = inductionVariable_1;
              inductionVariable_1 = inductionVariable_1 + 1 | 0;
              _this__u8e3s4.ye(x + a_0 | 0, y + row | 0, (a_0 % 3 | 0) === 1 ? _this__u8e3s4.ab(wall, 16777215, 0.45) : ink, owner);
            }
             while (inductionVariable_1 < 3);
        }
         while (!(a_0 === last_0));
      break;
    case 6:
      var progression = step(until(1, (across - side | 0) - 3 | 0), 5);
      var inductionVariable_2 = progression.s_1;
      var last_1 = progression.t_1;
      var step_0 = progression.u_1;
      if (step_0 > 0 && inductionVariable_2 <= last_1 || (step_0 < 0 && last_1 <= inductionVariable_2))
        do {
          var a_1 = inductionVariable_2;
          inductionVariable_2 = inductionVariable_2 + step_0 | 0;
          var inductionVariable_3 = -1;
          if (inductionVariable_3 < 3)
            do {
              var row_0 = inductionVariable_3;
              inductionVariable_3 = inductionVariable_3 + 1 | 0;
              var inductionVariable_4 = 0;
              if (inductionVariable_4 < 3)
                do {
                  var b_0 = inductionVariable_4;
                  inductionVariable_4 = inductionVariable_4 + 1 | 0;
                  _this__u8e3s4.ye((x + a_1 | 0) + b_0 | 0, y + row_0 | 0, !((row_0 % 2 | 0) === 0) ? 4015700 : 5661300, owner);
                }
                 while (inductionVariable_4 < 3);
            }
             while (inductionVariable_3 < 3);
        }
         while (!(a_1 === last_1));
      return Unit_instance;
    case 4:
      var inductionVariable_5 = front.s_1;
      var last_2 = front.t_1;
      if (inductionVariable_5 <= last_2)
        do {
          var a_2 = inductionVariable_5;
          inductionVariable_5 = inductionVariable_5 + 1 | 0;
          _this__u8e3s4.ye(x + a_2 | 0, y - 2 | 0, (a_2 % 2 | 0) === 1 ? 16773312 : 16757575, owner);
          _this__u8e3s4.ye(x + a_2 | 0, y - 1 | 0, 2756630, owner);
          _this__u8e3s4.ye(x + a_2 | 0, y + 1 | 0, 16767370, owner);
        }
         while (!(a_2 === last_2));
      break;
    case 2:
      var inductionVariable_6 = front.s_1;
      var last_3 = front.t_1;
      if (inductionVariable_6 <= last_3)
        do {
          var a_3 = inductionVariable_6;
          inductionVariable_6 = inductionVariable_6 + 1 | 0;
          var inductionVariable_7 = 0;
          if (inductionVariable_7 < 3)
            do {
              var row_1 = inductionVariable_7;
              inductionVariable_7 = inductionVariable_7 + 1 | 0;
              _this__u8e3s4.ye(x + a_3 | 0, y + row_1 | 0, (a_3 % 4 | 0) === 0 || (!((a_3 % 4 | 0) === 2) && row_1 === 0) ? bright : 16767370, owner);
            }
             while (inductionVariable_7 < 3);
        }
         while (!(a_3 === last_3));
      break;
    case 3:
      var inductionVariable_8 = front.s_1;
      var last_4 = front.t_1;
      if (inductionVariable_8 <= last_4)
        do {
          var a_4 = inductionVariable_8;
          inductionVariable_8 = inductionVariable_8 + 1 | 0;
          var inductionVariable_9 = 0;
          if (inductionVariable_9 < 3)
            do {
              var row_2 = inductionVariable_9;
              inductionVariable_9 = inductionVariable_9 + 1 | 0;
              _this__u8e3s4.ye(x + a_4 | 0, y + row_2 | 0, (a_4 % 4 | 0) === 0 ? ink : _this__u8e3s4.ab(10475760, 16771504, _this__u8e3s4.ze(seed, a_4) * 0.6), owner);
            }
             while (inductionVariable_9 < 3);
        }
         while (!(a_4 === last_4));
      break;
    case 0:
      break;
    default:
      noWhenBranchMatchedException();
      break;
  }
  _this__u8e3s4.ye(center, ground - 1 | 0, door, owner);
  _this__u8e3s4.ye(center, ground - 2 | 0, door, owner);
}
function drawAlone(_this__u8e3s4, thing, x, y, radius, owner, most) {
  most = most === VOID ? Infinity : most;
  _init_properties_CosmosTown_kt__3nbcn0();
  // Inline function 'kotlin.math.min' call
  var size = Math.min(radius, most);
  // Inline function 'kotlin.math.max' call
  var b = _this__u8e3s4.me(size * 1.5);
  var across = Math.max(1, b);
  // Inline function 'kotlin.math.max' call
  var b_0 = _this__u8e3s4.me(size * 1.35);
  var up = Math.max(1, b_0);
  drawHouse(_this__u8e3s4, _this__u8e3s4.me(x - across / 2), across, _this__u8e3s4.me(y + size * 0.7), up, thing.kc_1, owner, Companion_instance_15.te(thing.hc_1));
}
function inTown(_this__u8e3s4, node) {
  _init_properties_CosmosTown_kt__3nbcn0();
  var tmp = Arrangement_TOWN_getInstance();
  return _this__u8e3s4.zf(tmp, node, inTown$lambda(_this__u8e3s4, node));
}
function drawTown(_this__u8e3s4, x, y, scale, node, owner) {
  _init_properties_CosmosTown_kt__3nbcn0();
  if (_this__u8e3s4.rd_1 * scale < 5) {
    _this__u8e3s4.nf(x, y, 16770734, owner);
    _this__u8e3s4.nf(x + 1, y, 16764794, owner);
    _this__u8e3s4.nf(x, y - 1, 14267002, owner);
    return Unit_instance;
  }
  var things = _this__u8e3s4.pe(node);
  var isFull = scale === 1.0;
  // Inline function 'kotlin.collections.map' call
  var this_0 = inTown(_this__u8e3s4, node);
  // Inline function 'kotlin.collections.mapTo' call
  var destination = ArrayList_init_$Create$_0(collectionSizeOrDefault(this_0, 10));
  var _iterator__ex2g4s = this_0.g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var tmp$ret$2 = new Circle(x + (item.bf_1 - _this__u8e3s4.he_1) * scale, y + (item.cf_1 - _this__u8e3s4.ie_1) * scale, item.df_1);
    destination.e(tmp$ret$2);
  }
  var places = destination;
  // Inline function 'kotlin.collections.forEachIndexed' call
  var index = 0;
  var _iterator__ex2g4s_0 = things.g();
  while (_iterator__ex2g4s_0.h()) {
    var item_0 = _iterator__ex2g4s_0.i();
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    var index_0 = checkIndexOverflow(_unary__edvuaz);
    var place = places.o(index_0);
    var radius = place.df_1 * scale * 1.12;
    // Inline function 'kotlin.math.max' call
    var b = _this__u8e3s4.je(place.cf_1 - radius * 0.55);
    var inductionVariable = Math.max(0, b);
    var tmp0 = _this__u8e3s4.sd_1;
    // Inline function 'kotlin.math.min' call
    var b_0 = _this__u8e3s4.je(place.cf_1 + radius * 0.95) + 1 | 0;
    // Inline function 'kotlin.math.max' call
    var b_1 = Math.min(tmp0, b_0);
    var last = Math.max(0, b_1);
    if (inductionVariable < last)
      do {
        var row = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        var progression = _this__u8e3s4.pa(place.bf_1, radius * 1.25, _this__u8e3s4.rd_1);
        var inductionVariable_0 = progression.s_1;
        var last_0 = progression.t_1;
        if (inductionVariable_0 <= last_0)
          do {
            var column = inductionVariable_0;
            inductionVariable_0 = inductionVariable_0 + 1 | 0;
            var across = (column - place.bf_1) / 1.22;
            var down = (row - place.cf_1 - radius * 0.2) / 0.72;
            // Inline function 'kotlin.math.hypot' call
            var distance = hypot(across, down) / radius + (Pixel_instance.gb(column / 4, row / 3, item_0.kc_1) - 0.5) * 0.35;
            if (distance < 1) {
              _this__u8e3s4.pf(column, row, ((column + imul_0(row, 3) | 0) % 7 | 0) === 0 ? 5659750 : 4672599, isFull ? 0.86 : 0.75, owner);
            }
          }
           while (!(column === last_0));
      }
       while (inductionVariable < last);
  }
  var _iterator__ex2g4s_1 = roads(inTown(_this__u8e3s4, node)).g();
  while (_iterator__ex2g4s_1.h()) {
    var _destruct__k2r9zo = _iterator__ex2g4s_1.i();
    var start = _destruct__k2r9zo.i6();
    var end = _destruct__k2r9zo.j6();
    var from = places.o(end);
    var to = places.o(start);
    var first = from.cf_1 + from.df_1 * scale * 0.62;
    var last_1 = to.cf_1 + to.df_1 * scale * 0.62;
    var inductionVariable_1 = 0;
    var last_2 = isFull ? 3 : 1;
    if (inductionVariable_1 < last_2)
      do {
        var lane = inductionVariable_1;
        inductionVariable_1 = inductionVariable_1 + 1 | 0;
        var isMiddle = isFull && lane === 1;
        _this__u8e3s4.tf(from.bf_1, first + lane, to.bf_1, last_1 + lane, isMiddle ? 12168838 : 3159101, isFull ? 0.95 : 0.8, isMiddle ? 2 : 0);
      }
       while (inductionVariable_1 < last_2);
  }
  var tmp = get_indices_0(things);
  var tmp_0 = drawTown$lambda(places);
  var _iterator__ex2g4s_2 = sortedWith(tmp, compareBy([tmp_0, drawTown$lambda_0])).g();
  while (_iterator__ex2g4s_2.h()) {
    var index_1 = _iterator__ex2g4s_2.i();
    var thing = things.o(index_1);
    var place_0 = places.o(index_1);
    if (thing.jc_1) {
      var tmp_1 = scale * place_0.df_1 * 2.12 / _this__u8e3s4.rd_1;
      drawBlock(_this__u8e3s4, place_0.bf_1, place_0.cf_1, tmp_1, thing.fc_1, owner == null ? index_1 : owner);
    } else {
      var tmp_2 = place_0.df_1 * scale * 0.8;
      drawAlone(_this__u8e3s4, thing, place_0.bf_1, place_0.cf_1, tmp_2, owner == null ? index_1 : owner);
    }
  }
}
function drawCity(_this__u8e3s4, node) {
  _init_properties_CosmosTown_kt__3nbcn0();
  var seed = _this__u8e3s4.oe(node);
  var ground = _this__u8e3s4.ab(climateAroundCity(_this__u8e3s4, node), 1317690, 0.46);
  var inductionVariable = 0;
  var last = _this__u8e3s4.sd_1;
  if (inductionVariable < last)
    do {
      var y = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var inductionVariable_0 = 0;
      var last_0 = _this__u8e3s4.rd_1;
      if (inductionVariable_0 < last_0)
        do {
          var x = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var woods = _this__u8e3s4.bb(x / 9, y / 6, seed);
          var leaves = _this__u8e3s4.bb(x / 3, y / 2.4, seed + 3 | 0);
          var color = _this__u8e3s4.ab(ground, 991012, _this__u8e3s4.ia((0.55 - woods) * 2 + (0.5 - leaves), 0.0, 0.75));
          if (woods > 0.62 && leaves > 0.5)
            color = _this__u8e3s4.ze(x, y) < 0.4 ? 1918003 : 2577984;
          // Inline function 'kotlin.math.sin' call
          var x_0 = x / _this__u8e3s4.rd_1 * 5 + (seed % 6 | 0);
          var tmp$ret$0 = Math.sin(x_0);
          // Inline function 'kotlin.math.abs' call
          var x_1 = y - _this__u8e3s4.sd_1 * (0.8 + tmp$ret$0 * 0.09);
          var river = Math.abs(x_1);
          if (river < 2.2)
            color = _this__u8e3s4.ab(2779796, 11064548, _this__u8e3s4.ma(x >> 1, y, seed) < 0.08 ? 0.5 : 0.0);
          _this__u8e3s4.wd_1[imul_0(y, _this__u8e3s4.rd_1) + x | 0] = color;
        }
         while (inductionVariable_0 < last_0);
    }
     while (inductionVariable < last);
  drawTown(_this__u8e3s4, _this__u8e3s4.he_1, _this__u8e3s4.ie_1, 1.0, node, null);
  var places = inTown(_this__u8e3s4, node);
  // Inline function 'kotlin.collections.forEachIndexed' call
  var index = 0;
  var _iterator__ex2g4s = _this__u8e3s4.pe(node).g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    var index_0 = checkIndexOverflow(_unary__edvuaz);
    var place = places.o(index_0);
    _this__u8e3s4.vf(place, index_0);
    _this__u8e3s4.zd_1.e(new Tag(index_0, place.bf_1, place.cf_1 + place.df_1 * 0.85 + 1, place.df_1 * 2, true, VOID, VOID, true));
    if (item.jc_1) {
      _this__u8e3s4.wf(index_0, place.bf_1, place.cf_1, _this__u8e3s4.he_1, _this__u8e3s4.ie_1, place.df_1 * 2.12 / _this__u8e3s4.rd_1);
    }
  }
}
function get_street(_this__u8e3s4) {
  _init_properties_CosmosTown_kt__3nbcn0();
  return (_this__u8e3s4.sd_1 - imul_0(_this__u8e3s4.ud_1, 4) | 0) - 2 | 0;
}
function words(name, keepingSpaces) {
  keepingSpaces = keepingSpaces === VOID ? false : keepingSpaces;
  _init_properties_CosmosTown_kt__3nbcn0();
  var words = arrayListOf([StringBuilder_init_$Create$_0()]);
  var inductionVariable = 0;
  var last_0 = name.length;
  while (inductionVariable < last_0) {
    var character = charCodeAt(name, inductionVariable);
    inductionVariable = inductionVariable + 1 | 0;
    last(words).a5(character);
    if (contains_0(' -._', character)) {
      words.e(StringBuilder_init_$Create$_0());
    }
  }
  // Inline function 'kotlin.collections.map' call
  // Inline function 'kotlin.collections.mapTo' call
  var destination = ArrayList_init_$Create$_0(collectionSizeOrDefault(words, 10));
  var _iterator__ex2g4s = words.g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var tmp$ret$2 = keepingSpaces ? item.toString() : toString_1(trim(item));
    destination.e(tmp$ret$2);
  }
  return destination;
}
function plots(_this__u8e3s4, node) {
  _init_properties_CosmosTown_kt__3nbcn0();
  var tmp0_elvis_lhs = _this__u8e3s4.ge_1.d1(node);
  var tmp;
  if (tmp0_elvis_lhs == null) {
    // Inline function 'kotlin.run' call
    var things = _this__u8e3s4.pe(node);
    var count = things.j();
    if (count === 0)
      return emptyList();
    // Inline function 'kotlin.math.max' call
    var b = (_this__u8e3s4.rd_1 - 4 | 0) / count | 0;
    var most = Math.max(5, b);
    // Inline function 'kotlin.collections.map' call
    // Inline function 'kotlin.collections.mapTo' call
    var destination = ArrayList_init_$Create$_0(collectionSizeOrDefault(things, 10));
    var _iterator__ex2g4s = things.g();
    while (_iterator__ex2g4s.h()) {
      var item = _iterator__ex2g4s.i();
      // Inline function 'kotlin.collections.maxOf' call
      var iterator = words(item.hc_1).g();
      if (!iterator.h())
        throw NoSuchElementException_init_$Create$();
      var it = iterator.i();
      var maxValue = codePointCount(it, 0, it.length);
      while (iterator.h()) {
        var it_0 = iterator.i();
        var v = codePointCount(it_0, 0, it_0.length);
        if (compareTo(maxValue, v) < 0) {
          maxValue = v;
        }
      }
      var word = maxValue;
      // Inline function 'kotlin.math.max' call
      var tmp$ret$9 = Math.max(word, 7);
      var tmp_0 = imul_0(tmp$ret$9, _this__u8e3s4.td_1) + 2 | 0;
      // Inline function 'kotlin.math.max' call
      var b_0 = imul_0(14, _this__u8e3s4.td_1);
      var tmp$ret$10 = Math.max(most, b_0);
      var tmp$ret$5 = _this__u8e3s4.ia(tmp_0, 5.0, tmp$ret$10);
      destination.e(tmp$ret$5);
    }
    var needs = destination;
    var total = sum(needs);
    var room = _this__u8e3s4.rd_1 - 4 | 0;
    // Inline function 'kotlin.math.min' call
    var b_1 = room / total;
    var squeeze = Math.min(1.0, b_1);
    // Inline function 'kotlin.math.max' call
    var b_2 = (room - total) / count;
    var extra = Math.max(0.0, b_2);
    // Inline function 'kotlin.collections.map' call
    // Inline function 'kotlin.collections.mapTo' call
    var destination_0 = ArrayList_init_$Create$_0(collectionSizeOrDefault(needs, 10));
    var _iterator__ex2g4s_0 = needs.g();
    while (_iterator__ex2g4s_0.h()) {
      var item_0 = _iterator__ex2g4s_0.i();
      var tmp0 = item_0 * squeeze + extra;
      // Inline function 'kotlin.math.min' call
      var b_3 = 30 + imul_0(4, _this__u8e3s4.td_1) | 0;
      var tmp$ret$16 = Math.min(tmp0, b_3);
      // Inline function 'kotlin.math.max' call
      var b_4 = _this__u8e3s4.je(tmp$ret$16);
      var tmp$ret$15 = Math.max(4, b_4);
      destination_0.e(tmp$ret$15);
    }
    var widths = destination_0;
    var tmp_1 = get_street(_this__u8e3s4);
    // Inline function 'kotlin.math.max' call
    var b_5 = imul_0(_this__u8e3s4.ud_1, 2) + 8 | 0;
    var high = tmp_1 - Math.max(10, b_5) | 0;
    var biggest = toNumber(things.o(0).ic_1);
    // Inline function 'kotlin.arrayOfNulls' call
    var plots = Array(count);
    // Inline function 'kotlin.math.max' call
    var b_6 = (_this__u8e3s4.rd_1 - sum_0(widths) | 0) / 2 | 0;
    var x = Math.max(1, b_6);
    var tmp_2 = get_indices_0(things);
    var tmp_3 = plots$lambda(_this__u8e3s4, things);
    var _iterator__ex2g4s_1 = sortedWith(tmp_2, compareBy([tmp_3, plots$lambda_0])).g();
    while (_iterator__ex2g4s_1.h()) {
      var index = _iterator__ex2g4s_1.i();
      var tmp_4 = x;
      var tmp_5 = widths.o(index) - 1 | 0;
      // Inline function 'kotlin.Long.div' call
      var this_0 = things.o(index).ic_1;
      // Inline function 'kotlin.math.sqrt' call
      var x_0 = toNumber(this_0) / biggest;
      var tmp$ret$22 = Math.sqrt(x_0);
      // Inline function 'kotlin.math.max' call
      var b_7 = _this__u8e3s4.me(high * tmp$ret$22);
      var tmp$ret$23 = Math.max(5, b_7);
      plots[index] = new Plot(tmp_4, tmp_5, tmp$ret$23);
      x = x + widths.o(index) | 0;
    }
    // Inline function 'kotlin.collections.map' call
    // Inline function 'kotlin.collections.mapTo' call
    var destination_1 = ArrayList_init_$Create$_0(plots.length);
    var inductionVariable = 0;
    var last = plots.length;
    while (inductionVariable < last) {
      var item_1 = plots[inductionVariable];
      inductionVariable = inductionVariable + 1 | 0;
      var tmp$ret$26 = ensureNotNull(item_1);
      destination_1.e(tmp$ret$26);
    }
    // Inline function 'kotlin.also' call
    // Inline function 'kotlin.collections.set' call
    _this__u8e3s4.ge_1.p2(node, destination_1);
    tmp = destination_1;
  } else {
    tmp = tmp0_elvis_lhs;
  }
  return tmp;
}
function drawBlock(_this__u8e3s4, x, y, scale, node, owner) {
  _init_properties_CosmosTown_kt__3nbcn0();
  var ground = y + (get_street(_this__u8e3s4) - _this__u8e3s4.ie_1) * scale;
  var across = _this__u8e3s4.rd_1 * scale;
  if (scale < 1) {
    var progression = _this__u8e3s4.pa(x, across * 0.44, _this__u8e3s4.rd_1);
    var inductionVariable = progression.s_1;
    var last = progression.t_1;
    if (inductionVariable <= last)
      do {
        var column = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        _this__u8e3s4.pf(column, _this__u8e3s4.me(ground), 9278886, 0.8, owner);
        if (across > 20) {
          _this__u8e3s4.pf(column, _this__u8e3s4.me(ground) + 1 | 0, 2435638, 0.8, owner);
        }
      }
       while (!(column === last));
  }
  var plots_0 = plots(_this__u8e3s4, node);
  // Inline function 'kotlin.collections.forEachIndexed' call
  var index = 0;
  var _iterator__ex2g4s = _this__u8e3s4.pe(node).g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    var index_0 = checkIndexOverflow(_unary__edvuaz);
    var plot = plots_0.o(index_0);
    var left = _this__u8e3s4.me(x + (plot.ef_1 - _this__u8e3s4.he_1) * scale);
    var tmp0 = left + 1 | 0;
    // Inline function 'kotlin.math.max' call
    var b = _this__u8e3s4.me(x + ((plot.ef_1 + plot.ff_1 | 0) - _this__u8e3s4.he_1) * scale);
    var right = Math.max(tmp0, b);
    // Inline function 'kotlin.math.max' call
    var b_0 = _this__u8e3s4.me(plot.gf_1 * scale);
    var up = Math.max(1, b_0);
    if (item.jc_1) {
      var tmp = right - left | 0;
      var tmp_0 = _this__u8e3s4.me(ground);
      drawHouse(_this__u8e3s4, left, tmp, tmp_0, up, item.kc_1, owner == null ? index_0 : owner, VOID, wall(item.kc_1), floorShares(_this__u8e3s4, item.fc_1));
    } else {
      var tmp_1 = right - left | 0;
      var tmp_2 = _this__u8e3s4.me(ground);
      drawHouse(_this__u8e3s4, left, tmp_1, tmp_2, up, item.kc_1, owner == null ? index_0 : owner, Companion_instance_15.te(item.hc_1));
    }
  }
}
function drawNeighbourhood(_this__u8e3s4, node) {
  _init_properties_CosmosTown_kt__3nbcn0();
  var ground = get_street(_this__u8e3s4);
  var seed = _this__u8e3s4.oe(node);
  var plots_0 = plots(_this__u8e3s4, node);
  var shell = get_shell(_this__u8e3s4);
  drawDusk(_this__u8e3s4, ground, seed);
  var x = 3;
  while (x < _this__u8e3s4.rd_1) {
    if (_this__u8e3s4.ze(x, seed) < 0.5) {
      drawTree(_this__u8e3s4, x, ground, seed);
    } else {
      drawLamp(_this__u8e3s4, x, ground);
    }
    x = x + (15 + _this__u8e3s4.je(_this__u8e3s4.ze(seed, x) * 9) | 0) | 0;
  }
  drawBlock(_this__u8e3s4, _this__u8e3s4.he_1, _this__u8e3s4.ie_1, 1.0, node, null);
  // Inline function 'kotlin.collections.forEachIndexed' call
  var index = 0;
  var _iterator__ex2g4s = _this__u8e3s4.pe(node).g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    var index_0 = checkIndexOverflow(_unary__edvuaz);
    var plot = plots_0.o(index_0);
    // Inline function 'kotlin.math.max' call
    var b = plot.ef_1;
    var tmp = Math.max(0, b);
    var tmp0 = _this__u8e3s4.rd_1;
    // Inline function 'kotlin.math.min' call
    var b_0 = plot.ef_1 + plot.ff_1 | 0;
    // Inline function 'kotlin.math.max' call
    var b_1 = Math.min(tmp0, b_0);
    var tmp$ret$4 = Math.max(0, b_1);
    var columns = until(tmp, tmp$ret$4);
    var inductionVariable = columns.s_1;
    var last = columns.t_1;
    if (inductionVariable <= last)
      do {
        var column = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        _this__u8e3s4.xd_1[imul_0(ground, _this__u8e3s4.rd_1) + column | 0] = toShort(index_0);
      }
       while (!(column === last));
    // Inline function 'kotlin.math.max' call
    var b_2 = ground - plot.gf_1 | 0;
    var top = Math.max(0, b_2);
    // Inline function 'kotlin.math.max' call
    var b_3 = top - 8 | 0;
    var inductionVariable_0 = Math.max(0, b_3);
    var last_0 = top;
    if (inductionVariable_0 < last_0)
      $l$loop: do {
        var row = inductionVariable_0;
        inductionVariable_0 = inductionVariable_0 + 1 | 0;
        var tmp$ret$7;
        $l$block_0: {
          // Inline function 'kotlin.collections.any' call
          var tmp_0;
          if (isInterface(columns, Collection)) {
            tmp_0 = columns.p();
          } else {
            tmp_0 = false;
          }
          if (tmp_0) {
            tmp$ret$7 = false;
            break $l$block_0;
          }
          var inductionVariable_1 = columns.s_1;
          var last_1 = columns.t_1;
          if (inductionVariable_1 <= last_1)
            do {
              var element = inductionVariable_1;
              inductionVariable_1 = inductionVariable_1 + 1 | 0;
              var it = element;
              if (!_this__u8e3s4.yd_1[imul_0(row, _this__u8e3s4.rd_1) + it | 0] && !(_this__u8e3s4.xd_1[imul_0(row, _this__u8e3s4.rd_1) + it | 0] === index_0)) {
                tmp$ret$7 = true;
                break $l$block_0;
              }
            }
             while (!(element === last_1));
          tmp$ret$7 = false;
        }
        if (tmp$ret$7) {
          top = row;
          break $l$loop;
        }
      }
       while (inductionVariable_0 < last_0);
    var center = plot.ef_1 + plot.ff_1 / 2;
    var tmp_1 = ground + 2 | 0;
    var tmp_2 = plot.ff_1;
    // Inline function 'kotlin.math.max' call
    var b_4 = top - _this__u8e3s4.ud_1 | 0;
    var tmp$ret$9 = Math.max(0, b_4);
    _this__u8e3s4.zd_1.e(new Tag(index_0, center, tmp_1, tmp_2, true, VOID, VOID, VOID, VOID, true, VOID, tmp$ret$9));
    if (item.jc_1) {
      _this__u8e3s4.ne(index_0, center, ground - plot.gf_1 / 2, shell.md_1 + shell.nd_1 / 2, shell.pd_1 - shell.od_1 / 2, plot.ff_1 / shell.nd_1, plot.gf_1 / shell.od_1);
    }
  }
  drawCar(_this__u8e3s4, _this__u8e3s4.je(_this__u8e3s4.rd_1 * 0.2), ground, 12077119);
  drawCar(_this__u8e3s4, _this__u8e3s4.je(_this__u8e3s4.rd_1 * 0.63), ground, 5208496);
}
function drawHouse$storey($floors, share) {
  var index = 0;
  var sum = 0.0;
  $l$loop: while (index < ($floors.j() - 1 | 0)) {
    sum = sum + $floors.o(index);
    if (!(sum < share))
      break $l$loop;
    index = index + 1 | 0;
  }
  return index;
}
function inTown$lambda($this_inTown, $node) {
  return function () {
    return $this_inTown.cg($this_inTown.pe($node), $this_inTown.ag(), VOID, 0.46);
  };
}
function drawTown$lambda($places) {
  return function (it) {
    return $places.o(it).cf_1;
  };
}
function drawTown$lambda_0(it) {
  _init_properties_CosmosTown_kt__3nbcn0();
  return it;
}
function plots$lambda($$this$run, $things) {
  return function (it) {
    return $$this$run.ze($things.o(it).kc_1, 3);
  };
}
function plots$lambda_0(it) {
  _init_properties_CosmosTown_kt__3nbcn0();
  return it;
}
function Kind_VIDEO_getInstance() {
  Kind_initEntries();
  return Kind_VIDEO_instance;
}
function Kind_IMAGE_getInstance() {
  Kind_initEntries();
  return Kind_IMAGE_instance;
}
function Kind_ARCHIVE_getInstance() {
  Kind_initEntries();
  return Kind_ARCHIVE_instance;
}
function Kind_AUDIO_getInstance() {
  Kind_initEntries();
  return Kind_AUDIO_instance;
}
function Kind_DATA_getInstance() {
  Kind_initEntries();
  return Kind_DATA_instance;
}
function Kind_TEXT_getInstance() {
  Kind_initEntries();
  return Kind_TEXT_instance;
}
function Kind_CODE_getInstance() {
  Kind_initEntries();
  return Kind_CODE_instance;
}
function Kind_OTHER_getInstance() {
  Kind_initEntries();
  return Kind_OTHER_instance;
}
function Roof_GABLE_getInstance() {
  Roof_initEntries();
  return Roof_GABLE_instance;
}
function Roof_HIP_getInstance() {
  Roof_initEntries();
  return Roof_HIP_instance;
}
function Roof_FLAT_getInstance() {
  Roof_initEntries();
  return Roof_FLAT_instance;
}
function Roof_MAST_getInstance() {
  Roof_initEntries();
  return Roof_MAST_instance;
}
function Roof_TANK_getInstance() {
  Roof_initEntries();
  return Roof_TANK_instance;
}
function Roof_STEPS_getInstance() {
  Roof_initEntries();
  return Roof_STEPS_instance;
}
function Roof_GARDEN_getInstance() {
  Roof_initEntries();
  return Roof_GARDEN_instance;
}
function Roof_SPIRE_getInstance() {
  Roof_initEntries();
  return Roof_SPIRE_instance;
}
function Roof_HELIPAD_getInstance() {
  Roof_initEntries();
  return Roof_HELIPAD_instance;
}
function Roof_SIGN_getInstance() {
  Roof_initEntries();
  return Roof_SIGN_instance;
}
function Roof_DOME_getInstance() {
  Roof_initEntries();
  return Roof_DOME_instance;
}
function Roof_ARCH_getInstance() {
  Roof_initEntries();
  return Roof_ARCH_instance;
}
function Roof_TANKS_getInstance() {
  Roof_initEntries();
  return Roof_TANKS_instance;
}
function Base_DOOR_getInstance() {
  Base_initEntries();
  return Base_DOOR_instance;
}
function Base_SHOP_getInstance() {
  Base_initEntries();
  return Base_SHOP_instance;
}
function Base_ARCADE_getInstance() {
  Base_initEntries();
  return Base_ARCADE_instance;
}
function Base_GLASS_getInstance() {
  Base_initEntries();
  return Base_GLASS_instance;
}
function Base_MARQUEE_getInstance() {
  Base_initEntries();
  return Base_MARQUEE_instance;
}
function Base_COLUMNS_getInstance() {
  Base_initEntries();
  return Base_COLUMNS_instance;
}
function Base_GATE_getInstance() {
  Base_initEntries();
  return Base_GATE_instance;
}
var properties_initialized_CosmosTown_kt_f05jfm;
function _init_properties_CosmosTown_kt__3nbcn0() {
  if (!properties_initialized_CosmosTown_kt_f05jfm) {
    properties_initialized_CosmosTown_kt_f05jfm = true;
    DESIGNS = mapOf([to(Kind_VIDEO_getInstance(), new Design(Roof_SIGN_getInstance(), 4, Base_MARQUEE_getInstance(), 9191238)), to(Kind_IMAGE_getInstance(), new Design(Roof_GABLE_getInstance(), 5, Base_COLUMNS_getInstance(), 10852998)), to(Kind_ARCHIVE_getInstance(), new Design(Roof_ARCH_getInstance(), 6, Base_GATE_getInstance(), 8022608)), to(Kind_AUDIO_getInstance(), new Design(Roof_DOME_getInstance(), 1, Base_ARCADE_getInstance(), 7035526)), to(Kind_DATA_getInstance(), new Design(Roof_TANKS_getInstance(), 6, Base_GATE_getInstance(), 6255748)), to(Kind_TEXT_getInstance(), new Design(Roof_GABLE_getInstance(), 1, Base_COLUMNS_getInstance(), 9075814)), to(Kind_CODE_getInstance(), new Design(Roof_MAST_getInstance(), 2, Base_GLASS_getInstance(), 3893900))]);
    // Inline function 'kotlin.arrayOf' call
    // Inline function 'kotlin.js.unsafeCast' call
    // Inline function 'kotlin.js.asDynamic' call
    SMALL_ROOFS = [Roof_GABLE_getInstance(), Roof_GABLE_getInstance(), Roof_HIP_getInstance(), Roof_FLAT_getInstance()];
    // Inline function 'kotlin.arrayOf' call
    // Inline function 'kotlin.js.unsafeCast' call
    // Inline function 'kotlin.js.asDynamic' call
    TALL_ROOFS = [Roof_MAST_getInstance(), Roof_TANK_getInstance(), Roof_STEPS_getInstance(), Roof_GARDEN_getInstance(), Roof_SPIRE_getInstance(), Roof_FLAT_getInstance(), Roof_HELIPAD_getInstance(), Roof_SIGN_getInstance()];
    // Inline function 'kotlin.arrayOf' call
    // Inline function 'kotlin.js.unsafeCast' call
    // Inline function 'kotlin.js.asDynamic' call
    SMALL_BASES = [Base_DOOR_getInstance(), Base_SHOP_getInstance(), Base_DOOR_getInstance()];
    // Inline function 'kotlin.arrayOf' call
    // Inline function 'kotlin.js.unsafeCast' call
    // Inline function 'kotlin.js.asDynamic' call
    TALL_BASES = [Base_DOOR_getInstance(), Base_SHOP_getInstance(), Base_ARCADE_getInstance(), Base_GLASS_getInstance(), Base_DOOR_getInstance()];
    // Inline function 'kotlin.intArrayOf' call
    WALLS = new Int32Array([3825559, 3110016, 8806474, 4550499, 5268122, 7173766, 10115656, 8092246, 5921400, 4160104]);
    // Inline function 'kotlin.intArrayOf' call
    GLOW = new Int32Array([16767370, 16763755, 16772797]);
    // Inline function 'kotlin.intArrayOf' call
    DUSK = new Int32Array([659746, 858158, 1188671, 1782352, 3360092, 6115157, 8213832]);
    // Inline function 'kotlin.intArrayOf' call
    LEAVES = new Int32Array([3107658, 4029775, 2776149]);
    // Inline function 'kotlin.intArrayOf' call
    TILES = new Int32Array([10111546, 5917266, 4871528, 9067066]);
    // Inline function 'kotlin.intArrayOf' call
    SIGNS = new Int32Array([16748456, 9429247, 16767370]);
    // Inline function 'kotlin.intArrayOf' call
    AWNINGS = new Int32Array([12731708, 3963484, 4155816]);
  }
}
function get_RINGS() {
  _init_properties_CosmosWorld_kt__kw300m();
  return RINGS;
}
var RINGS;
function get_SIDES() {
  _init_properties_CosmosWorld_kt__kw300m();
  return SIDES;
}
var SIDES;
function get_MOUNTAIN() {
  _init_properties_CosmosWorld_kt__kw300m();
  return MOUNTAIN;
}
var MOUNTAIN;
function get_TREE() {
  _init_properties_CosmosWorld_kt__kw300m();
  return TREE;
}
var TREE;
function Look(sea, shore, land, air, dot) {
  this.yg_1 = sea;
  this.zg_1 = shore;
  this.ah_1 = land;
  this.bh_1 = air;
  this.ch_1 = dot;
}
function Ground(land, country, inland) {
  this.ph_1 = land;
  this.qh_1 = country;
  this.rh_1 = inland;
}
function Companion_16() {
  Companion_instance_16 = this;
  this.dh_1 = 170.0;
  this.eh_1 = 100.0;
  var tmp = this;
  // Inline function 'kotlin.intArrayOf' call
  var tmp$ret$0 = new Int32Array([6266202, 4161365, 12886626, 9413207, 10728358, 11694928]);
  var tmp_0 = new Look(1857156, 4166328, tmp$ret$0, 7979263, 7319768);
  // Inline function 'kotlin.intArrayOf' call
  var tmp$ret$1 = new Int32Array([8823372, 5081674, 13677414, 7314010, 11845002, 10123850]);
  var tmp_1 = new Look(1928038, 4960410, tmp$ret$1, 8843472, 6539688);
  // Inline function 'kotlin.intArrayOf' call
  var tmp$ret$2 = new Int32Array([13208152, 11891022, 14264432, 10707018, 13607300, 9394760]);
  var tmp_2 = new Look(5910312, 9391930, tmp$ret$2, 16756874, 14256738);
  // Inline function 'kotlin.intArrayOf' call
  var tmp$ret$3 = new Int32Array([14674672, 12768994, 11125455, 15331570, 9678525, 12176848]);
  var tmp_3 = new Look(3829658, 8370392, tmp$ret$3, 14086399, 12903152);
  // Inline function 'kotlin.intArrayOf' call
  var tmp$ret$4 = new Int32Array([8358490, 6257256, 11047530, 9075306, 6982266, 11573882]);
  tmp.fh_1 = listOf_0([tmp_0, tmp_1, tmp_2, tmp_3, new Look(2764636, 5923496, tmp$ret$4, 11056383, 10134744)]);
  var tmp_4 = this;
  // Inline function 'kotlin.intArrayOf' call
  tmp_4.gh_1 = new Int32Array([0, 1, 2, 0, 3, 4, 0]);
}
protoOf(Companion_16).hh = function (seed) {
  return this.fh_1.o(this.gh_1[seed % 7 | 0]);
};
var Companion_instance_16;
function Companion_getInstance_16() {
  if (Companion_instance_16 == null)
    new Companion_16();
  return Companion_instance_16;
}
function CosmosWorld(seed, lands, countries) {
  Companion_getInstance_16();
  this.sh_1 = seed;
  this.th_1 = lands;
  this.uh_1 = countries;
  this.vh_1 = Companion_getInstance_16().hh(this.sh_1);
}
protoOf(CosmosWorld).wh = function (x, y, detail) {
  var dx = (Pixel_instance.bb(x / 17, y / 17, this.sh_1) - 0.5) * 19;
  var dy = (Pixel_instance.bb(x / 17 + 40, y / 17, this.sh_1 + 3 | 0) - 0.5) * 17;
  if (detail > 0) {
    dx = dx + (Pixel_instance.bb(x / 2.7, y / 2.7, this.sh_1 + 5 | 0) - 0.5) * 2.3;
    dy = dy + (Pixel_instance.bb(x / 2.7 + 9, y / 2.7, this.sh_1 + 6 | 0) - 0.5) * 2.3;
  }
  if (detail > 1) {
    dx = dx + (Pixel_instance.bb(x / 0.6, y / 0.6, this.sh_1 + 8 | 0) - 0.5) * 0.5;
    dy = dy + (Pixel_instance.bb(x / 0.6 + 9, y / 0.6, this.sh_1 + 9 | 0) - 0.5) * 0.5;
  }
  var px = Pixel_instance.ia(x + dx, 0.001, 170.0 - 0.001);
  var py = Pixel_instance.ia(y + dy, 0.001, 100.0 - 0.001);
  var tmp0 = this.th_1;
  var tmp$ret$0;
  $l$block: {
    // Inline function 'kotlin.collections.indexOfFirst' call
    var index = 0;
    var _iterator__ex2g4s = tmp0.g();
    while (_iterator__ex2g4s.h()) {
      var item = _iterator__ex2g4s.i();
      if (item.i8(px, py)) {
        tmp$ret$0 = index;
        break $l$block;
      }
      index = index + 1 | 0;
    }
    tmp$ret$0 = -1;
  }
  var land = tmp$ret$0;
  if (land < 0)
    return null;
  var box = this.th_1.o(land);
  var tmp0_0 = box.c8_1;
  // Inline function 'kotlin.math.min' call
  var b = box.d8_1;
  var short = Math.min(tmp0_0, b);
  // Inline function 'kotlin.math.abs' call
  var x_0 = x + dx - box.a8_1 - box.c8_1 / 2;
  var u = Math.abs(x_0) / (box.c8_1 / 2);
  // Inline function 'kotlin.math.abs' call
  var x_1 = y + dy - box.b8_1 - box.d8_1 / 2;
  var v = Math.abs(x_1) / (box.d8_1 / 2);
  // Inline function 'kotlin.math.max' call
  var b_0 = Pixel_instance.bb(x * 3.4 / short + (this.sh_1 % 50 | 0), y * 3.4 / short, this.sh_1 + 8 | 0) - 0.44;
  var ragged = 0.035 + 0.42 * Math.max(0.0, b_0);
  // Inline function 'kotlin.math.sqrt' call
  var x_2 = u * u * u * u + v * v * v * v;
  // Inline function 'kotlin.math.sqrt' call
  var x_3 = Math.sqrt(x_2);
  var inland = (1 - Math.sqrt(x_3)) * short / 2 - short * ragged;
  var ground = new Ground(land, -1, inland);
  var tmp;
  if (inland > 0) {
    // Inline function 'kotlin.collections.isNotEmpty' call
    tmp = !this.uh_1.o(land).p();
  } else {
    tmp = false;
  }
  if (tmp) {
    var bend = short / 9 * 1.6;
    var cx = Pixel_instance.ia(px + (Pixel_instance.bb(x / 3.6, y / 3.6, this.sh_1 + 21 | 0) - 0.5) * bend, box.a8_1 + 0.001, box.a8_1 + box.c8_1 - 0.001);
    var cy = Pixel_instance.ia(py + (Pixel_instance.bb(x / 3.6 + 7, y / 3.6, this.sh_1 + 22 | 0) - 0.5) * bend, box.b8_1 + 0.001, box.b8_1 + box.d8_1 - 0.001);
    var tmp_0 = ground;
    var tmp0_1 = this.uh_1.o(land);
    var tmp$ret$9;
    $l$block_0: {
      // Inline function 'kotlin.collections.indexOfFirst' call
      var index_0 = 0;
      var _iterator__ex2g4s_0 = tmp0_1.g();
      while (_iterator__ex2g4s_0.h()) {
        var item_0 = _iterator__ex2g4s_0.i();
        if (item_0.i8(cx, cy)) {
          tmp$ret$9 = index_0;
          break $l$block_0;
        }
        index_0 = index_0 + 1 | 0;
      }
      tmp$ret$9 = -1;
    }
    tmp_0.qh_1 = tmp$ret$9;
  }
  return ground;
};
protoOf(CosmosWorld).xh = function (land, country) {
  var color = this.vh_1.ah_1[(this.sh_1 + land | 0) % 6 | 0];
  return country < 0 ? color : Pixel_instance.ab(color, this.vh_1.ah_1[(((this.sh_1 + land | 0) + imul_0(country, 2) | 0) + 1 | 0) % 6 | 0], 0.55);
};
protoOf(CosmosWorld).yh = function (x, y, ground, detail) {
  var isClose = detail > 0;
  if (ground == null || !(ground.rh_1 > 0))
    return Pixel_instance.ab(this.vh_1.zg_1, this.vh_1.yg_1, Pixel_instance.ia((!(ground == null) ? -ground.rh_1 : 3.0) * (isClose ? 1.5 : 0.8), 0.0, 1.0));
  var base = this.xh(ground.ph_1, ground.qh_1);
  var hills = Pixel_instance.bb(x / 8, y / 8, this.sh_1 + imul_0(ground.ph_1, 9) | 0);
  var bushes = isClose ? Pixel_instance.bb(x / 1.5, y / 1.5, this.sh_1 + 4 | 0) : 0.5;
  var color = Pixel_instance.ab(base, Pixel_instance.ab(base, 2046508, 0.55), Pixel_instance.ia((0.56 - hills) * 2.4 + (0.5 - bushes) * 1.2, 0.0, 0.8));
  if (hills > 0.6)
    color = Pixel_instance.ab(color, 10721930, Pixel_instance.ia((hills - 0.6) * 5, 0.0, 0.75));
  if (hills > 0.69)
    color = Pixel_instance.ab(color, 15791349, Pixel_instance.ia((hills - 0.69) * 18, 0.0, 0.9));
  if (isClose && bushes < 0.24)
    color = Pixel_instance.ab(this.vh_1.zg_1, this.vh_1.yg_1, 0.3);
  if (ground.rh_1 < (isClose ? 0.35 : 1.0))
    color = Pixel_instance.ab(color, 15391140, 0.5);
  return color;
};
function View(area, painter, near) {
  near = near === VOID ? 1.0 : near;
  var tmp = this;
  var tmp0 = painter.rd_1 * 0.84 / area.c8_1;
  // Inline function 'kotlin.math.min' call
  var b = painter.sd_1 * 0.86 / area.d8_1;
  tmp.zh_1 = near * Math.min(tmp0, b);
  this.ai_1 = area.g8();
  this.bi_1 = area.h8();
}
function get_globeRadius(_this__u8e3s4) {
  _init_properties_CosmosWorld_kt__kw300m();
  var tmp0 = _this__u8e3s4.sd_1 * 0.475;
  // Inline function 'kotlin.math.min' call
  var b = _this__u8e3s4.rd_1 * 0.36;
  return Math.min(tmp0, b);
}
function shares(things) {
  _init_properties_CosmosWorld_kt__kw300m();
  // Inline function 'kotlin.collections.fold' call
  var accumulator = 0.0;
  var _iterator__ex2g4s = things.g();
  while (_iterator__ex2g4s.h()) {
    var element = _iterator__ex2g4s.i();
    accumulator = accumulator + toNumber(element.ic_1);
  }
  var tmp = accumulator;
  // Inline function 'kotlin.math.max' call
  var a = things.j();
  // Inline function 'kotlin.math.min' call
  var b = 0.5 / Math.max(a, 1);
  var least = tmp * Math.min(0.06, b);
  // Inline function 'kotlin.collections.map' call
  // Inline function 'kotlin.collections.mapTo' call
  var destination = ArrayList_init_$Create$_0(collectionSizeOrDefault(things, 10));
  var _iterator__ex2g4s_0 = things.g();
  while (_iterator__ex2g4s_0.h()) {
    var item = _iterator__ex2g4s_0.i();
    // Inline function 'kotlin.math.max' call
    var a_0 = toNumber(item.ic_1);
    var tmp$ret$6 = Math.max(a_0, least);
    destination.e(tmp$ret$6);
  }
  return destination;
}
function world(_this__u8e3s4, node, visited) {
  visited = visited === VOID ? -1 : visited;
  _init_properties_CosmosWorld_kt__kw300m();
  var tmp0_elvis_lhs = _this__u8e3s4.fe_1.d1(to(node, visited));
  var tmp;
  if (tmp0_elvis_lhs == null) {
    // Inline function 'kotlin.run' call
    var things = _this__u8e3s4.pe(node);
    var lands = _this__u8e3s4.af(shares(things), new Area(0.0, 0.0, 170.0, 100.0));
    var tmp_0;
    var tmp_1;
    if (visited < 0) {
      tmp_1 = true;
    } else {
      var tmp$ret$2;
      $l$block_0: {
        // Inline function 'kotlin.collections.any' call
        var tmp_2;
        if (isInterface(things, Collection)) {
          tmp_2 = things.p();
        } else {
          tmp_2 = false;
        }
        if (tmp_2) {
          tmp$ret$2 = false;
          break $l$block_0;
        }
        var _iterator__ex2g4s = things.g();
        while (_iterator__ex2g4s.h()) {
          var element = _iterator__ex2g4s.i();
          if (element.fc_1 === visited) {
            tmp$ret$2 = true;
            break $l$block_0;
          }
        }
        tmp$ret$2 = false;
      }
      tmp_1 = tmp$ret$2;
    }
    if (tmp_1) {
      tmp_0 = -1;
    } else {
      tmp_0 = _this__u8e3s4.yf(visited, node);
    }
    var stranger = tmp_0;
    // Inline function 'kotlin.collections.map' call
    var this_0 = get_indices_0(things);
    // Inline function 'kotlin.collections.mapTo' call
    var destination = ArrayList_init_$Create$_0(collectionSizeOrDefault(this_0, 10));
    var inductionVariable = this_0.s_1;
    var last = this_0.t_1;
    if (inductionVariable <= last)
      do {
        var item = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        var land = item;
        var inner = land === stranger ? visited : things.o(land).jc_1 ? things.o(land).fc_1 : -1;
        var tmp$ret$6 = inner < 0 ? emptyList() : _this__u8e3s4.af(shares(_this__u8e3s4.pe(inner)), lands.o(land));
        destination.e(tmp$ret$6);
      }
       while (!(item === last));
    var countries = destination;
    // Inline function 'kotlin.also' call
    var this_1 = new CosmosWorld(_this__u8e3s4.oe(node), lands, countries);
    var tmp0 = _this__u8e3s4.fe_1;
    // Inline function 'kotlin.collections.set' call
    var key = to(node, visited);
    tmp0.p2(key, this_1);
    tmp = this_1;
  } else {
    tmp = tmp0_elvis_lhs;
  }
  return tmp;
}
function discX(x, y) {
  _init_properties_CosmosWorld_kt__kw300m();
  var v = y / 100.0 * 2 - 1;
  var tmp = x / 170.0 * 2 - 1;
  // Inline function 'kotlin.math.sqrt' call
  var x_0 = 1 - v * v / 2;
  return tmp * Math.sqrt(x_0);
}
function discY(x, y) {
  _init_properties_CosmosWorld_kt__kw300m();
  var u = x / 170.0 * 2 - 1;
  var tmp = y / 100.0 * 2 - 1;
  // Inline function 'kotlin.math.sqrt' call
  var x_0 = 1 - u * u / 2;
  return tmp * Math.sqrt(x_0);
}
function drawGlobe(_this__u8e3s4, x, y, radius, node, owner) {
  _init_properties_CosmosWorld_kt__kw300m();
  var world_0 = world(_this__u8e3s4, node);
  // Inline function 'kotlin.math.sqrt' call
  var root = 2 * Math.sqrt(2.0);
  var isLarge = radius > 14;
  var hasRing = _this__u8e3s4.ze(world_0.sh_1, 5) < 0.3 && radius > 3;
  if (hasRing) {
    drawGlobe$drawRing(_this__u8e3s4, radius, x, y, false);
  }
  var progression = _this__u8e3s4.pa(y, radius + 3, _this__u8e3s4.sd_1);
  var inductionVariable = progression.s_1;
  var last = progression.t_1;
  if (inductionVariable <= last)
    do {
      var row = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var progression_0 = _this__u8e3s4.pa(x, radius + 3, _this__u8e3s4.rd_1);
      var inductionVariable_0 = progression_0.s_1;
      var last_0 = progression_0.t_1;
      if (inductionVariable_0 <= last_0)
        $l$loop: do {
          var column = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var nx = (column - x) / radius;
          var ny = (row - y) / radius;
          var square = nx * nx + ny * ny;
          if (square > 1) {
            // Inline function 'kotlin.math.sqrt' call
            var away = (Math.sqrt(square) - 1) * radius;
            var air = isLarge ? 3.4 : 1.2;
            if (away < air) {
              _this__u8e3s4.qf(column, row, world_0.vh_1.bh_1, 0.46 * (1 - away / air) * _this__u8e3s4.ia(0.75 - nx * 0.7 - ny * 0.3, 0.1, 1.0));
            }
            continue $l$loop;
          }
          var a = nx * nx - ny * ny;
          // Inline function 'kotlin.math.max' call
          var b = 2 + a + root * nx;
          // Inline function 'kotlin.math.sqrt' call
          var x_0 = Math.max(0.0, b);
          var tmp = 0.5 * Math.sqrt(x_0);
          // Inline function 'kotlin.math.max' call
          var b_0 = 2 + a - root * nx;
          // Inline function 'kotlin.math.sqrt' call
          var x_1 = Math.max(0.0, b_0);
          var u = tmp - 0.5 * Math.sqrt(x_1);
          // Inline function 'kotlin.math.max' call
          var b_1 = 2 - a + root * ny;
          // Inline function 'kotlin.math.sqrt' call
          var x_2 = Math.max(0.0, b_1);
          var tmp_0 = 0.5 * Math.sqrt(x_2);
          // Inline function 'kotlin.math.max' call
          var b_2 = 2 - a - root * ny;
          // Inline function 'kotlin.math.sqrt' call
          var x_3 = Math.max(0.0, b_2);
          var v = tmp_0 - 0.5 * Math.sqrt(x_3);
          var mapX = (u + 1) * 170.0 / 2;
          var mapY = (v + 1) * 100.0 / 2;
          var ground = world_0.wh(mapX, mapY, 0);
          var color = world_0.yh(mapX, mapY, ground, 0);
          // Inline function 'kotlin.math.abs' call
          if (Math.abs(v) > 0.93)
            color = _this__u8e3s4.ab(color, 15660278, 0.8);
          var cloud = _this__u8e3s4.bb(mapX / 17 + (world_0.sh_1 % 9 | 0), mapY / 7, world_0.sh_1 + 31 | 0);
          if (cloud > 0.64)
            color = _this__u8e3s4.ab(color, 16317436, _this__u8e3s4.ia((cloud - 0.64) * 5, 0.0, 0.42));
          var tmp_1 = -nx * 0.6 - ny * 0.4;
          // Inline function 'kotlin.math.sqrt' call
          var x_4 = 1 - square;
          var tmp$ret$11 = Math.sqrt(x_4);
          var light = _this__u8e3s4.ia(0.26 + (tmp_1 + tmp$ret$11 * 0.62) * 0.86, 0.1, 1.1);
          color = light > 1 ? _this__u8e3s4.ab(color, 16777215, light - 1) : _this__u8e3s4.ab(263951, color, light);
          var land = !(ground == null) && ground.rh_1 > 0 ? ground.ph_1 : null;
          var tmp_2 = color;
          var tmp_3 = square > 0.95 ? 0.78 : 1.0;
          _this__u8e3s4.pf(column, row, tmp_2, tmp_3, owner == null ? land : owner);
        }
         while (!(column === last_0));
    }
     while (!(row === last));
  if (hasRing) {
    drawGlobe$drawRing(_this__u8e3s4, radius, x, y, true);
  }
}
function drawPlanet(_this__u8e3s4, node) {
  _init_properties_CosmosWorld_kt__kw300m();
  var radius = get_globeRadius(_this__u8e3s4);
  var world_0 = world(_this__u8e3s4, node);
  drawSpace(_this__u8e3s4, _this__u8e3s4.oe(node), 1451335, 2764626);
  drawGlobe(_this__u8e3s4, _this__u8e3s4.he_1, _this__u8e3s4.ie_1, radius, node, null);
  // Inline function 'kotlin.collections.forEachIndexed' call
  var index = 0;
  var _iterator__ex2g4s = _this__u8e3s4.pe(node).g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    var index_0 = checkIndexOverflow(_unary__edvuaz);
    var land = world_0.th_1.o(index_0);
    var x = _this__u8e3s4.he_1 + discX(land.g8(), land.h8()) * radius;
    var y = _this__u8e3s4.ie_1 + discY(land.g8(), land.h8()) * radius;
    if (item.jc_1) {
      var _iterator__ex2g4s_0 = zip(_this__u8e3s4.pe(item.fc_1), world_0.uh_1.o(index_0)).g();
      $l$loop: while (_iterator__ex2g4s_0.h()) {
        var _destruct__k2r9zo = _iterator__ex2g4s_0.i();
        var country = _destruct__k2r9zo.i6();
        var area = _destruct__k2r9zo.j6();
        if (!country.jc_1)
          continue $l$loop;
        var lx = _this__u8e3s4.he_1 + discX(area.g8(), area.h8()) * radius;
        var ly = _this__u8e3s4.ie_1 + discY(area.g8(), area.h8()) * radius;
        _this__u8e3s4.nf(lx, ly, 16769696, index_0);
        _this__u8e3s4.sf(lx + 1, ly, 16765050, 0.6);
        _this__u8e3s4.sf(lx - 1, ly, 16765050, 0.35);
      }
      var inner = (new View(land, _this__u8e3s4)).zh_1;
      var tmp = radius * 2 / 170.0 * 0.86 / inner;
      // Inline function 'kotlin.math.min' call
      var b = radius * 2 / 100.0 * 0.86 / inner;
      var tmp$ret$2 = Math.min(0.9, b);
      _this__u8e3s4.ne(index_0, x, y, _this__u8e3s4.he_1, _this__u8e3s4.ie_1, tmp, tmp$ret$2);
    }
    _this__u8e3s4.zd_1.e(new Tag(index_0, x, y - _this__u8e3s4.ud_1, land.c8_1 / 170.0 * 2 * radius * 0.8, true, true, land.d8_1 / 100.0 * 2 * radius * 0.8));
  }
}
function land(_this__u8e3s4, node) {
  _init_properties_CosmosWorld_kt__kw300m();
  return world(_this__u8e3s4, _this__u8e3s4.c9(node), node).th_1.o(_this__u8e3s4.yf(node, _this__u8e3s4.c9(node)));
}
function country(_this__u8e3s4, node) {
  _init_properties_CosmosWorld_kt__kw300m();
  var continent = _this__u8e3s4.c9(node);
  var planet = _this__u8e3s4.c9(continent);
  return world(_this__u8e3s4, planet, continent).uh_1.o(_this__u8e3s4.yf(continent, planet)).o(_this__u8e3s4.yf(node, continent));
}
function inCountry(_this__u8e3s4, node) {
  _init_properties_CosmosWorld_kt__kw300m();
  var tmp = Arrangement_COUNTRY_getInstance();
  return _this__u8e3s4.zf(tmp, node, inCountry$lambda(_this__u8e3s4, node));
}
function drawMap(_this__u8e3s4, world, view, night, region) {
  _init_properties_CosmosWorld_kt__kw300m();
  var detail = view.zh_1 > 9 ? 2 : 1;
  var borders = new Int32Array(imul_0(_this__u8e3s4.rd_1, _this__u8e3s4.sd_1));
  var inductionVariable = 0;
  var last = _this__u8e3s4.sd_1;
  if (inductionVariable < last)
    do {
      var y = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var inductionVariable_0 = 0;
      var last_0 = _this__u8e3s4.rd_1;
      if (inductionVariable_0 < last_0)
        do {
          var x = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var mapX = view.ai_1 + (x - _this__u8e3s4.he_1) / view.zh_1;
          var mapY = view.bi_1 + (y - _this__u8e3s4.ie_1) / view.zh_1;
          var isOff = mapX < -9 || mapY < -9 || mapX >= 170.0 + 9 || mapY >= 100.0 + 9;
          var ground = isOff ? null : world.wh(mapX, mapY, detail);
          var color = world.yh(mapX, mapY, ground, detail);
          var index = imul_0(y, _this__u8e3s4.rd_1) + x | 0;
          var chance = _this__u8e3s4.ma(x, y, 3);
          if (!(ground == null) && ground.rh_1 > 0) {
            if (chance < 0.07)
              color = _this__u8e3s4.ab(color, 1848612, 0.25);
            var place = region(ground);
            if (place === -2)
              color = _this__u8e3s4.ab(color, 857380, 0.45);
            else {
              _this__u8e3s4.yd_1[index] = false;
            }
            if (place >= 0) {
              _this__u8e3s4.xd_1[index] = toShort(place);
            }
            borders[index] = (imul_0(ground.ph_1, 64) + ground.qh_1 | 0) + 2 | 0;
          } else if (chance < 0.02) {
            color = _this__u8e3s4.ab(color, 13625584, 0.35);
          }
          _this__u8e3s4.wd_1[index] = _this__u8e3s4.ab(color, 1317690, night);
        }
         while (inductionVariable_0 < last_0);
    }
     while (inductionVariable < last);
  var inductionVariable_1 = 0;
  var last_1 = _this__u8e3s4.sd_1 - 1 | 0;
  if (inductionVariable_1 < last_1)
    do {
      var y_0 = inductionVariable_1;
      inductionVariable_1 = inductionVariable_1 + 1 | 0;
      var inductionVariable_2 = 0;
      var last_2 = _this__u8e3s4.rd_1 - 1 | 0;
      if (inductionVariable_2 < last_2)
        do {
          var x_0 = inductionVariable_2;
          inductionVariable_2 = inductionVariable_2 + 1 | 0;
          var index_0 = imul_0(y_0, _this__u8e3s4.rd_1) + x_0 | 0;
          var here = borders[index_0];
          var right = borders[index_0 + 1 | 0];
          var below = borders[index_0 + _this__u8e3s4.rd_1 | 0];
          if (!(here === 0) && (!(right === 0) && !(right === here) || (!(below === 0) && !(below === here)))) {
            _this__u8e3s4.wd_1[index_0] = _this__u8e3s4.ab(_this__u8e3s4.wd_1[index_0], 1774604, ((x_0 + y_0 | 0) % 4 | 0) < 3 ? 0.55 : 0.2);
          }
        }
         while (inductionVariable_2 < last_2);
    }
     while (inductionVariable_1 < last_1);
}
function drawPeaks(_this__u8e3s4, seed, count) {
  _init_properties_CosmosWorld_kt__kw300m();
  var inductionVariable = 0;
  if (inductionVariable < count)
    $l$loop_0: do {
      var index = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var x = _this__u8e3s4.me(_this__u8e3s4.ze(seed, index) * _this__u8e3s4.rd_1);
      var y = _this__u8e3s4.me(_this__u8e3s4.ma(seed, index, 9) * _this__u8e3s4.sd_1);
      if (x < 3 || y < 3 || (x + 3 | 0) >= _this__u8e3s4.rd_1 || y >= _this__u8e3s4.sd_1)
        continue $l$loop_0;
      var owner = _this__u8e3s4.xd_1[imul_0(y, _this__u8e3s4.rd_1) + x | 0];
      if (owner < 0 || !(_this__u8e3s4.xd_1[(imul_0(y, _this__u8e3s4.rd_1) + x | 0) - 3 | 0] === owner) || !(_this__u8e3s4.xd_1[(imul_0(y, _this__u8e3s4.rd_1) + x | 0) + 3 | 0] === owner) || !(_this__u8e3s4.xd_1[imul_0(y - 3 | 0, _this__u8e3s4.rd_1) + x | 0] === owner))
        continue $l$loop_0;
      var indexedObject = (index % 2 | 0) === 1 ? get_MOUNTAIN() : get_TREE();
      var inductionVariable_0 = 0;
      var last = indexedObject.length;
      while (inductionVariable_0 < last) {
        var _destruct__k2r9zo = indexedObject[inductionVariable_0];
        inductionVariable_0 = inductionVariable_0 + 1 | 0;
        // Inline function 'kotlin.collections.component1' call
        var dx = _destruct__k2r9zo[0];
        // Inline function 'kotlin.collections.component2' call
        var dy = _destruct__k2r9zo[1];
        // Inline function 'kotlin.collections.component3' call
        var color = _destruct__k2r9zo[2];
        _this__u8e3s4.ye(x + dx | 0, y + dy | 0, color, owner);
      }
    }
     while (inductionVariable < count);
}
function drawContinent(_this__u8e3s4, node) {
  _init_properties_CosmosWorld_kt__kw300m();
  var planet = _this__u8e3s4.c9(node);
  var world_0 = world(_this__u8e3s4, planet, node);
  var own = _this__u8e3s4.yf(node, planet);
  var view = new View(land(_this__u8e3s4, node), _this__u8e3s4);
  drawMap(_this__u8e3s4, world_0, view, 0.06, drawContinent$lambda(own));
  drawPeaks(_this__u8e3s4, _this__u8e3s4.oe(node), 90);
  // Inline function 'kotlin.collections.forEachIndexed' call
  var index = 0;
  var _iterator__ex2g4s = _this__u8e3s4.pe(node).g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    var index_0 = checkIndexOverflow(_unary__edvuaz);
    var area = world_0.uh_1.o(own).o(index_0);
    var x = _this__u8e3s4.he_1 + (area.g8() - view.ai_1) * view.zh_1;
    var y = _this__u8e3s4.ie_1 + (area.h8() - view.bi_1) * view.zh_1;
    if (item.jc_1) {
      var scale = view.zh_1 / (new View(area, _this__u8e3s4, 1.35)).zh_1;
      var _iterator__ex2g4s_0 = zip(_this__u8e3s4.pe(item.fc_1), inCountry(_this__u8e3s4, item.fc_1)).g();
      while (_iterator__ex2g4s_0.h()) {
        var _destruct__k2r9zo = _iterator__ex2g4s_0.i();
        var town = _destruct__k2r9zo.i6();
        var place = _destruct__k2r9zo.j6();
        var tx = x + (place.bf_1 - _this__u8e3s4.he_1) * scale;
        var ty = y + (place.cf_1 - _this__u8e3s4.ie_1) * scale;
        if (town.jc_1) {
          drawTown(_this__u8e3s4, tx, ty, scale * place.df_1 * 2.3 / _this__u8e3s4.rd_1, town.fc_1, index_0);
        } else {
          drawAlone(_this__u8e3s4, town, tx, ty, place.df_1 * scale, index_0, _this__u8e3s4.sd_1 * 0.13 * scale);
        }
      }
      _this__u8e3s4.wf(index_0, x, y, _this__u8e3s4.he_1, _this__u8e3s4.ie_1, scale);
    }
    _this__u8e3s4.zd_1.e(new Tag(index_0, x, y - area.d8_1 * view.zh_1 * 0.5 + 2, area.c8_1 * view.zh_1 * 0.8, true, true, area.d8_1 * view.zh_1));
  }
}
function drawCountry(_this__u8e3s4, node) {
  _init_properties_CosmosWorld_kt__kw300m();
  var continent = _this__u8e3s4.c9(node);
  var planet = _this__u8e3s4.c9(continent);
  var world_0 = world(_this__u8e3s4, planet, continent);
  var land = _this__u8e3s4.yf(continent, planet);
  var own = _this__u8e3s4.yf(node, continent);
  var tmp = new View(country(_this__u8e3s4, node), _this__u8e3s4, 1.35);
  drawMap(_this__u8e3s4, world_0, tmp, 0.14, drawCountry$lambda(land, own));
  var places = inCountry(_this__u8e3s4, node);
  var _iterator__ex2g4s = roads(places).g();
  while (_iterator__ex2g4s.h()) {
    var _destruct__k2r9zo = _iterator__ex2g4s.i();
    var start = _destruct__k2r9zo.i6();
    var end = _destruct__k2r9zo.j6();
    var from = places.o(end);
    var to = places.o(start);
    var bendX = (from.bf_1 + to.bf_1) / 2 + (_this__u8e3s4.ze(start, end) - 0.5) * 8;
    var bendY = (from.cf_1 + to.cf_1) / 2 + (_this__u8e3s4.ze(end, start) - 0.5) * 8;
    // Inline function 'kotlin.doubleArrayOf' call
    var tmp_0 = new Float64Array([from.bf_1, from.cf_1, bendX, bendY]);
    // Inline function 'kotlin.doubleArrayOf' call
    var tmp$ret$1 = new Float64Array([bendX, bendY, to.bf_1, to.cf_1]);
    var _iterator__ex2g4s_0 = listOf_0([tmp_0, tmp$ret$1]).g();
    while (_iterator__ex2g4s_0.h()) {
      var _destruct__k2r9zo_0 = _iterator__ex2g4s_0.i();
      // Inline function 'kotlin.collections.component1' call
      var x0 = _destruct__k2r9zo_0[0];
      // Inline function 'kotlin.collections.component2' call
      var y0 = _destruct__k2r9zo_0[1];
      // Inline function 'kotlin.collections.component3' call
      var x1 = _destruct__k2r9zo_0[2];
      // Inline function 'kotlin.collections.component4' call
      var y1 = _destruct__k2r9zo_0[3];
      _this__u8e3s4.uf(x0, y0 + from.df_1 * 0.5 + 1, x1, y1 + 1, 2106911, 0.4);
      _this__u8e3s4.uf(x0, y0 + from.df_1 * 0.5, x1, y1, 14208942, 0.75);
    }
  }
  // Inline function 'kotlin.collections.forEachIndexed' call
  var index = 0;
  var _iterator__ex2g4s_1 = _this__u8e3s4.pe(node).g();
  while (_iterator__ex2g4s_1.h()) {
    var item = _iterator__ex2g4s_1.i();
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    var index_0 = checkIndexOverflow(_unary__edvuaz);
    var place = places.o(index_0);
    if (item.jc_1) {
      var scale = place.df_1 * 2.3 / _this__u8e3s4.rd_1;
      drawTown(_this__u8e3s4, place.bf_1, place.cf_1, scale, item.fc_1, index_0);
      _this__u8e3s4.wf(index_0, place.bf_1, place.cf_1, _this__u8e3s4.he_1, _this__u8e3s4.ie_1, scale);
    } else {
      drawAlone(_this__u8e3s4, item, place.bf_1, place.cf_1, place.df_1, index_0, _this__u8e3s4.sd_1 * 0.13);
    }
    _this__u8e3s4.vf(place, index_0);
    _this__u8e3s4.zd_1.e(new Tag(index_0, place.bf_1, place.cf_1 + place.df_1 + 1, place.df_1 * 2, true, VOID, VOID, true));
  }
}
function roads(places) {
  _init_properties_CosmosWorld_kt__kw300m();
  // Inline function 'kotlin.collections.map' call
  var this_0 = until(1, places.j());
  // Inline function 'kotlin.collections.mapTo' call
  var destination = ArrayList_init_$Create$_0(collectionSizeOrDefault(this_0, 10));
  var inductionVariable = this_0.s_1;
  var last = this_0.t_1;
  if (inductionVariable <= last)
    do {
      var item = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var from = item;
      var tmp0 = until(0, from);
      var tmp$ret$3;
      $l$block: {
        // Inline function 'kotlin.collections.minBy' call
        var iterator = tmp0.g();
        if (!iterator.h())
          throw NoSuchElementException_init_$Create$();
        var minElem = iterator.i();
        if (!iterator.h()) {
          tmp$ret$3 = minElem;
          break $l$block;
        }
        var it = minElem;
        var tmp0_0 = places.o(from).bf_1 - places.o(it).bf_1;
        // Inline function 'kotlin.math.hypot' call
        var y = places.o(from).cf_1 - places.o(it).cf_1;
        var minValue = hypot(tmp0_0, y);
        do {
          var e = iterator.i();
          var tmp0_1 = places.o(from).bf_1 - places.o(e).bf_1;
          // Inline function 'kotlin.math.hypot' call
          var y_0 = places.o(from).cf_1 - places.o(e).cf_1;
          var v = hypot(tmp0_1, y_0);
          if (compareTo(minValue, v) > 0) {
            minElem = e;
            minValue = v;
          }
        }
         while (iterator.h());
        tmp$ret$3 = minElem;
      }
      var tmp$ret$2 = to(from, tmp$ret$3);
      destination.e(tmp$ret$2);
    }
     while (!(item === last));
  return destination;
}
function climateAroundCity(_this__u8e3s4, node) {
  _init_properties_CosmosWorld_kt__kw300m();
  var country = _this__u8e3s4.c9(node);
  var planet = _this__u8e3s4.c9(_this__u8e3s4.c9(country));
  return world(_this__u8e3s4, planet).xh(_this__u8e3s4.oe(country) % 5 | 0, _this__u8e3s4.oe(node) % 5 | 0);
}
function drawGlobe$drawRing($this_drawGlobe, $radius, $x, $y, inFront) {
  var inductionVariable = 0;
  var last = $this_drawGlobe.mf($radius * 20);
  if (inductionVariable < last)
    $l$loop: do {
      var step = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var angle = step / ($radius * 20) * 6.283;
      var tmp;
      // Inline function 'kotlin.math.sin' call
      if (!(Math.sin(angle) > 0 === inFront)) {
        tmp = true;
      } else {
        tmp = step >= $radius * 20;
      }
      if (tmp)
        continue $l$loop;
      var _iterator__ex2g4s = get_RINGS().g();
      while (_iterator__ex2g4s.h()) {
        var _destruct__k2r9zo = _iterator__ex2g4s.i();
        var reach = _destruct__k2r9zo.i6();
        var share = _destruct__k2r9zo.j6();
        // Inline function 'kotlin.math.cos' call
        var tmp_0 = $x + Math.cos(angle) * $radius * reach;
        // Inline function 'kotlin.math.sin' call
        var tmp_1 = $y + Math.sin(angle) * $radius * reach * 0.2;
        // Inline function 'kotlin.math.cos' call
        var tmp$ret$3 = Math.cos(angle);
        $this_drawGlobe.sf(tmp_0, tmp_1 + tmp$ret$3 * $radius * 0.16, 14930603, share);
      }
    }
     while (inductionVariable < last);
}
function inCountry$lambda$lambda($world, $view, $this_inCountry, $land, $country) {
  return function (x, y, radius) {
    var tmp0 = get_SIDES();
    var tmp$ret$0;
    $l$block: {
      // Inline function 'kotlin.collections.all' call
      var inductionVariable = 0;
      var last = tmp0.length;
      while (inductionVariable < last) {
        var element = tmp0[inductionVariable];
        inductionVariable = inductionVariable + 1 | 0;
        var ground = $world.wh($view.ai_1 + (x + element * radius - $this_inCountry.he_1) / $view.zh_1, $view.bi_1 + (y + radius * 0.4 - $this_inCountry.ie_1) / $view.zh_1, 1);
        if (!(!(ground == null) && ground.rh_1 >= 0.2 && ground.ph_1 === $land && ground.qh_1 === $country)) {
          tmp$ret$0 = false;
          break $l$block;
        }
      }
      tmp$ret$0 = true;
    }
    return tmp$ret$0;
  };
}
function inCountry$lambda($this_inCountry, $node) {
  return function () {
    var area = country($this_inCountry, $node);
    var view = new View(area, $this_inCountry, 1.35);
    var continent = $this_inCountry.c9($node);
    var planet = $this_inCountry.c9(continent);
    var world_0 = world($this_inCountry, planet, continent);
    var land = $this_inCountry.yf(continent, planet);
    var country_0 = $this_inCountry.yf($node, continent);
    var tmp0 = $this_inCountry.rd_1 - 4.0;
    // Inline function 'kotlin.math.min' call
    var b = area.c8_1 * view.zh_1;
    var across = Math.min(tmp0, b);
    var tmp0_0 = $this_inCountry.sd_1 - 4.0;
    // Inline function 'kotlin.math.min' call
    var b_0 = area.d8_1 * view.zh_1;
    var down = Math.min(tmp0_0, b_0);
    var tmp = $this_inCountry.pe($node);
    var tmp_0 = new Area(($this_inCountry.rd_1 - across) / 2, ($this_inCountry.sd_1 - down) / 2, across, down);
    return $this_inCountry.cg(tmp, tmp_0, VOID, 0.36, inCountry$lambda$lambda(world_0, view, $this_inCountry, land, country_0));
  };
}
function drawContinent$lambda($own) {
  return function (it) {
    return it.ph_1 === $own && it.qh_1 >= 0 ? it.qh_1 : -2;
  };
}
function drawCountry$lambda($land, $own) {
  return function (it) {
    return it.ph_1 === $land && (it.qh_1 === $own || it.qh_1 < 0) ? -1 : -2;
  };
}
var properties_initialized_CosmosWorld_kt_j0nreg;
function _init_properties_CosmosWorld_kt__kw300m() {
  if (!properties_initialized_CosmosWorld_kt_j0nreg) {
    properties_initialized_CosmosWorld_kt_j0nreg = true;
    RINGS = listOf_0([to(1.24, 0.45), to(1.33, 0.7), to(1.42, 0.35)]);
    // Inline function 'kotlin.doubleArrayOf' call
    SIDES = new Float64Array([-0.8, 0.0, 0.8]);
    // Inline function 'kotlin.intArrayOf' call
    var tmp = new Int32Array([0, -2, 15922678]);
    // Inline function 'kotlin.intArrayOf' call
    var tmp_0 = new Int32Array([-1, -1, 10985361]);
    // Inline function 'kotlin.intArrayOf' call
    var tmp_1 = new Int32Array([0, -1, 13090994]);
    // Inline function 'kotlin.intArrayOf' call
    var tmp_2 = new Int32Array([1, -1, 7301212]);
    // Inline function 'kotlin.intArrayOf' call
    var tmp_3 = new Int32Array([-2, 0, 9866880]);
    // Inline function 'kotlin.intArrayOf' call
    var tmp_4 = new Int32Array([-1, 0, 10985361]);
    // Inline function 'kotlin.intArrayOf' call
    var tmp_5 = new Int32Array([0, 0, 9143157]);
    // Inline function 'kotlin.intArrayOf' call
    var tmp_6 = new Int32Array([1, 0, 7301212]);
    // Inline function 'kotlin.intArrayOf' call
    // Inline function 'kotlin.arrayOf' call
    // Inline function 'kotlin.js.unsafeCast' call
    // Inline function 'kotlin.js.asDynamic' call
    MOUNTAIN = [tmp, tmp_0, tmp_1, tmp_2, tmp_3, tmp_4, tmp_5, tmp_6, new Int32Array([2, 0, 6051403])];
    // Inline function 'kotlin.intArrayOf' call
    var tmp_7 = new Int32Array([0, -1, 4029775]);
    // Inline function 'kotlin.intArrayOf' call
    var tmp_8 = new Int32Array([-1, 0, 2907966]);
    // Inline function 'kotlin.intArrayOf' call
    var tmp_9 = new Int32Array([0, 0, 2907966]);
    // Inline function 'kotlin.intArrayOf' call
    // Inline function 'kotlin.arrayOf' call
    // Inline function 'kotlin.js.unsafeCast' call
    // Inline function 'kotlin.js.asDynamic' call
    TREE = [tmp_7, tmp_8, tmp_9, new Int32Array([1, 0, 2907966])];
  }
}
function frame$axis($way, push, count, grow, place, inside, scale) {
  // Inline function 'kotlin.math.pow' call
  var zoom = Math.pow(grow, $way) * push;
  var tmp;
  // Inline function 'kotlin.math.abs' call
  var x = grow - 1;
  if (Math.abs(x) < 0.001) {
    tmp = place;
  } else {
    tmp = (grow * place - inside) / (grow - 1);
  }
  var still = tmp;
  var result = new Int32Array(imul_0(count, 2));
  var inductionVariable = 0;
  if (inductionVariable < count)
    do {
      var pixel = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var position = still + (pixel + 0.5 - still) / zoom;
      var index = inside + (position - place) / scale;
      // Inline function 'kotlin.math.floor' call
      var tmp$ret$2 = Math.floor(position);
      // Inline function 'kotlin.math.max' call
      var a = numberToInt(tmp$ret$2);
      var tmp0 = Math.max(a, 0);
      // Inline function 'kotlin.math.min' call
      var b = count - 1 | 0;
      result[pixel] = Math.min(tmp0, b);
      result[count + pixel | 0] = index >= 0 && index < count ? numberToInt(index) : -1;
    }
     while (inductionVariable < count);
  return result;
}
function CosmosZoom(outer, inner, node) {
  this.ci_1 = outer;
  this.di_1 = inner;
  this.ei_1 = this.ci_1.wg(node);
  this.fi_1 = new Int32Array(imul_0(this.ci_1.qa_1, this.ci_1.ra_1));
}
protoOf(CosmosZoom).dd = function (way) {
  var width = this.ci_1.qa_1;
  var height = this.ci_1.ra_1;
  if (!(this.di_1.qa_1 === width) || !(this.di_1.ra_1 === height))
    return this.ci_1.va_1;
  var growX = 1 / this.ei_1.ug_1;
  var growY = 1 / this.ei_1.vg_1;
  // Inline function 'kotlin.math.sin' call
  var x = 3.141592653589793 * way;
  var tmp = 0.3 * Math.sin(x);
  var tmp_0 = Pixel_instance;
  // Inline function 'kotlin.math.min' call
  var tmp$ret$1 = Math.min(growX, growY);
  var push = 1 + tmp * tmp_0.ia(1.8 - tmp$ret$1, 0.0, 1.0);
  var things = Pixel_instance.na(0.3, 0.72, way);
  var sky = Pixel_instance.na(0.55, 0.98, way);
  var solid = Pixel_instance.na(0.9, 1.0, way);
  var edge = 1 + (1 - way) * 22;
  var columns = frame$axis(way, push, width, growX, this.ei_1.qg_1, this.ei_1.sg_1, this.ei_1.ug_1);
  var rows = frame$axis(way, push, height, growY, this.ei_1.rg_1, this.ei_1.tg_1, this.ei_1.vg_1);
  var inductionVariable = 0;
  if (inductionVariable < height)
    do {
      var y = inductionVariable;
      inductionVariable = inductionVariable + 1 | 0;
      var outerRow = rows[y];
      var innerRow = rows[height + y | 0];
      var inductionVariable_0 = 0;
      if (inductionVariable_0 < width)
        do {
          var x_0 = inductionVariable_0;
          inductionVariable_0 = inductionVariable_0 + 1 | 0;
          var color = this.ci_1.va_1[imul_0(outerRow, width) + columns[x_0] | 0];
          var innerColumn = columns[width + x_0 | 0];
          if (innerRow >= 0 && innerColumn >= 0) {
            var index = imul_0(innerRow, width) + innerColumn | 0;
            // Inline function 'kotlin.math.min' call
            var b = (width - 1 | 0) - innerColumn | 0;
            var tmp0 = Math.min(innerColumn, b);
            // Inline function 'kotlin.math.min' call
            var b_0 = (height - 1 | 0) - innerRow | 0;
            // Inline function 'kotlin.math.min' call
            var b_1 = Math.min(innerRow, b_0);
            var margin = Math.min(tmp0, b_1);
            var tmp_1 = this.di_1.xa_1[index] ? sky : things;
            // Inline function 'kotlin.math.min' call
            var b_2 = (margin + 1 | 0) / edge + solid;
            var share = tmp_1 * Math.min(1.0, b_2);
            if (share > 0)
              color = Pixel_instance.ab(color, this.di_1.va_1[index], share);
          }
          this.fi_1[imul_0(y, width) + x_0 | 0] = color;
        }
         while (inductionVariable_0 < width);
    }
     while (inductionVariable < height);
  return this.fi_1;
};
function channel($this, a, b, share, shift) {
  var from = a >> shift & 255;
  var to = b >> shift & 255;
  // Inline function 'kotlin.math.max' call
  var a_0 = from + (to - from) * share + 0.5;
  // Inline function 'kotlin.math.min' call
  var a_1 = Math.max(a_0, 0.0);
  var tmp$ret$1 = Math.min(a_1, 255.0);
  return numberToInt(tmp$ret$1) << shift;
}
function Pixel() {
}
protoOf(Pixel).ab = function (a, b, share) {
  return channel(this, a, b, share, 16) | channel(this, a, b, share, 8) | channel(this, a, b, share, 0);
};
protoOf(Pixel).oh = function (stops, share) {
  var position = this.ia(share, 0.0, 1.0) * (stops.length - 1 | 0);
  var tmp0 = stops.length - 2 | 0;
  // Inline function 'kotlin.math.min' call
  var b = numberToInt(position);
  var index = Math.min(tmp0, b);
  return this.ab(stops[index], stops[index + 1 | 0], position - index);
};
protoOf(Pixel).ia = function (value, low, high) {
  // Inline function 'kotlin.math.min' call
  // Inline function 'kotlin.math.max' call
  var b = Math.min(high, value);
  return Math.max(low, b);
};
protoOf(Pixel).na = function (from, to, value) {
  var share = this.ia((value - from) / (to - from), 0.0, 1.0);
  return share * share * (3 - 2 * share);
};
protoOf(Pixel).ma = function (a, b, c) {
  var hash = (imul_0(a, 374761393) + imul_0(b, 668265263) | 0) + imul_0(c, 1440662683) | 0;
  hash = imul_0(hash ^ (hash >>> 13 | 0), 1274126177);
  hash = imul_0(hash ^ (hash >>> 15 | 0), 1103515245);
  // Inline function 'kotlin.toUInt' call
  var this_0 = hash ^ (hash >>> 16 | 0);
  // Inline function 'kotlin.UInt.toDouble' call
  var this_1 = _UInt___init__impl__l7qpdl(this_0);
  return uintToDouble(_UInt___get_data__impl__f0vqqw(this_1)) / 4.294967296E9;
};
protoOf(Pixel).zb = function (a, b, c, $super) {
  b = b === VOID ? 0 : b;
  c = c === VOID ? 0 : c;
  return $super === VOID ? this.ma(a, b, c) : $super.ma.call(this, a, b, c);
};
protoOf(Pixel).gb = function (x, y, seed) {
  // Inline function 'kotlin.math.floor' call
  var column = Math.floor(x);
  // Inline function 'kotlin.math.floor' call
  var row = Math.floor(y);
  var u = x - column;
  var v = y - row;
  u = u * u * (3 - 2 * u);
  v = v * v * (3 - 2 * v);
  var i = numberToInt(column);
  var j = numberToInt(row);
  var a = this.ma(i, j, seed);
  var b = this.ma(i + 1 | 0, j, seed);
  var c = this.ma(i, j + 1 | 0, seed);
  var d = this.ma(i + 1 | 0, j + 1 | 0, seed);
  return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
};
protoOf(Pixel).bb = function (x, y, seed) {
  return this.gb(x, y, seed) * 0.56 + this.gb(x * 2.1, y * 2.1, seed + 11 | 0) * 0.29 + this.gb(x * 4.3, y * 4.3, seed + 23 | 0) * 0.15;
};
protoOf(Pixel).xf = function (text) {
  var hash = 7;
  var index = 0;
  while (index < text.length) {
    var point = codePointAt(text, index);
    hash = imul_0(hash, 31) + point | 0;
    index = index + Character_instance.gi(point) | 0;
  }
  return hash & 16777215;
};
var Pixel_instance;
function Pixel_getInstance() {
  return Pixel_instance;
}
var MapStyle_SUNBURST_instance;
var MapStyle_TREEMAP_instance;
var MapStyle_COSMOS_instance;
function values_0() {
  return [MapStyle_SUNBURST_getInstance(), MapStyle_TREEMAP_getInstance(), MapStyle_COSMOS_getInstance()];
}
function get_entries_0() {
  if ($ENTRIES_0 == null)
    $ENTRIES_0 = enumEntries(values_0());
  return $ENTRIES_0;
}
var MapStyle_entriesInitialized;
function MapStyle_initEntries() {
  if (MapStyle_entriesInitialized)
    return Unit_instance;
  MapStyle_entriesInitialized = true;
  MapStyle_SUNBURST_instance = new MapStyle('SUNBURST', 0, 'Sunburst');
  MapStyle_TREEMAP_instance = new MapStyle('TREEMAP', 1, 'Treemap');
  MapStyle_COSMOS_instance = new MapStyle('COSMOS', 2, 'Cosmos');
}
var $ENTRIES_0;
function MapStyle(name, ordinal, title) {
  Enum.call(this, name, ordinal);
  this.ji_1 = title;
}
function MapElement(node, members, parent, bytes, depth, branch, start, end, tile) {
  start = start === VOID ? 0.0 : start;
  end = end === VOID ? 0.0 : end;
  tile = tile === VOID ? Companion_getInstance_9().z7_1 : tile;
  this.ki_1 = node;
  this.li_1 = members;
  this.mi_1 = parent;
  this.ni_1 = bytes;
  this.oi_1 = depth;
  this.pi_1 = branch;
  this.qi_1 = start;
  this.ri_1 = end;
  this.si_1 = tile;
  this.ti_1 = Companion_getInstance_7().q_1;
}
protoOf(MapElement).ui = function (node) {
  return this.ki_1 === node || (this.ki_1 < 0 && this.li_1.w(node));
};
function LayoutKey(version, focus, style, width, height, density) {
  this.vi_1 = version;
  this.wi_1 = focus;
  this.xi_1 = style;
  this.yi_1 = width;
  this.zi_1 = height;
  this.aj_1 = density;
}
protoOf(LayoutKey).toString = function () {
  return 'LayoutKey(version=' + this.vi_1 + ', focus=' + this.wi_1 + ', style=' + this.xi_1.toString() + ', width=' + this.yi_1 + ', height=' + this.zi_1 + ', density=' + this.aj_1 + ')';
};
protoOf(LayoutKey).hashCode = function () {
  var result = this.vi_1;
  result = imul_0(result, 31) + this.wi_1 | 0;
  result = imul_0(result, 31) + this.xi_1.hashCode() | 0;
  result = imul_0(result, 31) + this.yi_1 | 0;
  result = imul_0(result, 31) + this.zi_1 | 0;
  result = imul_0(result, 31) + getNumberHashCode(this.aj_1) | 0;
  return result;
};
protoOf(LayoutKey).equals = function (other) {
  if (this === other)
    return true;
  if (!(other instanceof LayoutKey))
    return false;
  if (!(this.vi_1 === other.vi_1))
    return false;
  if (!(this.wi_1 === other.wi_1))
    return false;
  if (!this.xi_1.equals(other.xi_1))
    return false;
  if (!(this.yi_1 === other.yi_1))
    return false;
  if (!(this.zi_1 === other.zi_1))
    return false;
  if (!equals(this.aj_1, other.aj_1))
    return false;
  return true;
};
function empty($this, key) {
  return new MapLayout(key, emptyList(), Companion_getInstance_7().q_1, 0);
}
function cosmos($this, tree, key) {
  if (key.yi_1 < 80 || key.zi_1 < 80)
    return empty($this, key);
  var picture = Companion_instance_12.if(tree, key.wi_1, key.yi_1 / 2 | 0, key.zi_1 / 2 | 0, 4, 8);
  var count = picture.ua_1.j();
  // Inline function 'kotlin.collections.mapIndexed' call
  var this_0 = picture.ua_1;
  // Inline function 'kotlin.collections.mapIndexedTo' call
  var destination = ArrayList_init_$Create$_0(collectionSizeOrDefault(this_0, 10));
  var index = 0;
  var _iterator__ex2g4s = this_0.g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var _unary__edvuaz = index;
    index = _unary__edvuaz + 1 | 0;
    var index_0 = checkIndexOverflow(_unary__edvuaz);
    var tmp$ret$2 = new MapElement(item.fc_1, item.gc_1, key.wi_1, item.ic_1, 0, item.fc_1 < 0 ? -1 : MapPalette_getInstance().dj(index_0, count));
    destination.e(tmp$ret$2);
  }
  var elements = destination;
  return new MapLayout(key, elements, get_indices_0(elements), 0, picture);
}
function Pending(element, node, depth, branch, start, span, area) {
  this.ej_1 = element;
  this.fj_1 = node;
  this.gj_1 = depth;
  this.hj_1 = branch;
  this.ij_1 = start;
  this.jj_1 = span;
  this.kj_1 = area;
}
function sunburst($this, tree, key) {
  var radius = empty($this, key).qj();
  if (compare(tree.d9(key.wi_1), new Long(0, 0)) <= 0 || radius <= 0)
    return empty($this, key);
  var elements = ArrayList_init_$Create$();
  var queue = arrayListOf([new Pending(-1, key.wi_1, 0, -1, 0.0, 2 * 3.141592653589793, Companion_getInstance_9().z7_1)]);
  var top = Companion_getInstance_7().q_1;
  var deepest = 0;
  var next = 0;
  while (next < queue.j()) {
    var _unary__edvuaz = next;
    next = _unary__edvuaz + 1 | 0;
    var at = queue.o(_unary__edvuaz);
    var total = toNumber(tree.d9(at.fj_1));
    var least = 4.0 / (radius * (0.22 + (at.gj_1 + 1 | 0) * (1 - 0.22) / 4) * key.aj_1);
    var children = tree.g9(at.fj_1);
    var tmp$ret$0;
    $l$block: {
      // Inline function 'kotlin.collections.indexOfFirst' call
      var index = 0;
      var _iterator__ex2g4s = children.g();
      while (_iterator__ex2g4s.h()) {
        var item = _iterator__ex2g4s.i();
        if (at.jj_1 * toNumber(tree.d9(item)) / total < least) {
          tmp$ret$0 = index;
          break $l$block;
        }
        index = index + 1 | 0;
      }
      tmp$ret$0 = -1;
    }
    // Inline function 'kotlin.let' call
    var it = tmp$ret$0;
    var cut = it < 0 ? children.j() : it;
    var first = elements.j();
    var sum = new Long(0, 0);
    var inductionVariable = 0;
    if (inductionVariable < cut)
      do {
        var offset = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        var child = children.o(offset);
        var bytes = tree.d9(child);
        var branch = at.hj_1 >= 0 ? at.hj_1 : MapPalette_getInstance().dj(offset, cut);
        var start = at.ij_1 + at.jj_1 * toNumber(sum) / total;
        sum = add(sum, bytes);
        var end = at.ij_1 + at.jj_1 * toNumber(sum) / total;
        elements.e(new MapElement(child, emptyList(), at.fj_1, bytes, at.gj_1, branch, start, end));
        if ((at.gj_1 + 1 | 0) < 4 && compare(bytes, new Long(0, 0)) > 0 && tree.h9(child)) {
          queue.e(new Pending(elements.j() - 1 | 0, child, at.gj_1 + 1 | 0, branch, start, end - start, Companion_getInstance_9().z7_1));
        }
      }
       while (inductionVariable < cut);
    var rest = drop(children, cut);
    // Inline function 'kotlin.collections.isNotEmpty' call
    if (!rest.p()) {
      // Inline function 'kotlin.collections.sumOf' call
      var sum_0 = new Long(0, 0);
      var _iterator__ex2g4s_0 = rest.g();
      while (_iterator__ex2g4s_0.h()) {
        var element = _iterator__ex2g4s_0.i();
        var tmp = sum_0;
        var tmp$ret$6 = tree.d9(element);
        sum_0 = add(tmp, tmp$ret$6);
      }
      var bytes_0 = sum_0;
      elements.e(new MapElement(-1, rest, at.fj_1, bytes_0, at.gj_1, -1, at.ij_1 + at.jj_1 * toNumber(sum) / total, at.ij_1 + at.jj_1 * toNumber(add(sum, bytes_0)) / total));
    }
    if (elements.j() > first) {
      var tmp0 = deepest;
      // Inline function 'kotlin.math.max' call
      var b = at.gj_1;
      deepest = Math.max(tmp0, b);
    }
    if (at.ej_1 < 0)
      top = until(first, elements.j());
    else
      elements.o(at.ej_1).ti_1 = until(first, elements.j());
  }
  return new MapLayout(key, elements, top, elements.p() ? 0 : deepest + 1 | 0);
}
function treemap($this, tree, key) {
  if (compare(tree.d9(key.wi_1), new Long(0, 0)) <= 0 || key.yi_1 <= 0 || key.zi_1 <= 0)
    return empty($this, key);
  var least = 100.0 / (key.aj_1 * key.aj_1);
  var elements = ArrayList_init_$Create$();
  var queue = arrayListOf([new Pending(-1, key.wi_1, 0, -1, 0.0, 0.0, new Area(0.0, 0.0, key.yi_1, key.zi_1))]);
  var top = Companion_getInstance_7().q_1;
  var next = 0;
  while (next < queue.j()) {
    var _unary__edvuaz = next;
    next = _unary__edvuaz + 1 | 0;
    var at = queue.o(_unary__edvuaz);
    var total = tree.d9(at.fj_1);
    var area = at.kj_1.c8_1 * at.kj_1.d8_1;
    var children = tree.g9(at.fj_1);
    var tmp$ret$0;
    $l$block: {
      // Inline function 'kotlin.collections.indexOfFirst' call
      var index = 0;
      var _iterator__ex2g4s = children.g();
      while (_iterator__ex2g4s.h()) {
        var item = _iterator__ex2g4s.i();
        if (area * toNumber(tree.d9(item)) / toNumber(total) < least) {
          tmp$ret$0 = index;
          break $l$block;
        }
        index = index + 1 | 0;
      }
      tmp$ret$0 = -1;
    }
    // Inline function 'kotlin.let' call
    var it = tmp$ret$0;
    var cut = it < 0 ? children.j() : it;
    var tmp0 = take(children, cut);
    // Inline function 'kotlin.collections.mapIndexedTo' call
    var destination = ArrayList_init_$Create$();
    var index_0 = 0;
    var _iterator__ex2g4s_0 = tmp0.g();
    while (_iterator__ex2g4s_0.h()) {
      var item_0 = _iterator__ex2g4s_0.i();
      var _unary__edvuaz_0 = index_0;
      index_0 = _unary__edvuaz_0 + 1 | 0;
      var offset = checkIndexOverflow(_unary__edvuaz_0);
      var tmp$ret$5 = new Triple(item_0, at.hj_1 >= 0 ? at.hj_1 : MapPalette_getInstance().dj(offset, cut), tree.d9(item_0));
      destination.e(tmp$ret$5);
    }
    var entries = destination;
    var rest = drop(children, cut);
    // Inline function 'kotlin.collections.isNotEmpty' call
    if (!rest.p()) {
      // Inline function 'kotlin.collections.sumOf' call
      var sum = new Long(0, 0);
      var _iterator__ex2g4s_1 = rest.g();
      while (_iterator__ex2g4s_1.h()) {
        var element = _iterator__ex2g4s_1.i();
        var tmp = sum;
        var tmp$ret$8 = tree.d9(element);
        sum = add(tmp, tmp$ret$8);
      }
      var tmp$ret$7 = sum;
      entries.e(new Triple(-1, -1, tmp$ret$7));
    }
    // Inline function 'kotlin.collections.sumOf' call
    var sum_0 = new Long(0, 0);
    var _iterator__ex2g4s_2 = entries.g();
    while (_iterator__ex2g4s_2.h()) {
      var element_0 = _iterator__ex2g4s_2.i();
      var tmp_0 = sum_0;
      var tmp$ret$10 = element_0.x7_1;
      sum_0 = add(tmp_0, tmp$ret$10);
    }
    var sum_1 = sum_0;
    if (compare(sum_1, total) < 0) {
      entries.e(new Triple(-2, -1, subtract(total, sum_1)));
    }
    // Inline function 'kotlin.collections.sortByDescending' call
    if (entries.j() > 1) {
      // Inline function 'kotlin.comparisons.compareByDescending' call
      var tmp_1 = MapLayout$Companion$treemap$lambda;
      var tmp$ret$12 = new sam$kotlin_Comparator$0_4(tmp_1);
      sortWith_0(entries, tmp$ret$12);
    }
    var first = elements.j();
    var tmp_2 = Squarify_instance;
    // Inline function 'kotlin.collections.map' call
    // Inline function 'kotlin.collections.mapTo' call
    var destination_0 = ArrayList_init_$Create$_0(collectionSizeOrDefault(entries, 10));
    var _iterator__ex2g4s_3 = entries.g();
    while (_iterator__ex2g4s_3.h()) {
      var item_1 = _iterator__ex2g4s_3.i();
      var tmp$ret$15 = toNumber(item_1.x7_1);
      destination_0.e(tmp$ret$15);
    }
    var _iterator__ex2g4s_4 = zip(entries, tmp_2.af(destination_0, at.kj_1)).g();
    $l$loop: while (_iterator__ex2g4s_4.h()) {
      var _destruct__k2r9zo = _iterator__ex2g4s_4.i();
      var entry = _destruct__k2r9zo.i6();
      var tile = _destruct__k2r9zo.j6();
      var node = entry.i6();
      var branch = entry.j6();
      var bytes = entry.y7();
      if (node === -2)
        continue $l$loop;
      elements.e(new MapElement(node, node < 0 ? rest : emptyList(), at.fj_1, bytes, at.gj_1, branch, VOID, VOID, tile));
      if (node >= 0 && (at.gj_1 + 1 | 0) < 6 && compare(bytes, new Long(0, 0)) > 0 && tree.h9(node) && tile.c8_1 >= 48 && tile.d8_1 >= 40) {
        queue.e(new Pending(elements.j() - 1 | 0, node, at.gj_1 + 1 | 0, branch, 0.0, 0.0, $this.zj(tile)));
      }
    }
    if (at.ej_1 < 0)
      top = until(first, elements.j());
    else
      elements.o(at.ej_1).ti_1 = until(first, elements.j());
  }
  return new MapLayout(key, elements, top, 0);
}
function sam$kotlin_Comparator$0_4(function_0) {
  this.ak_1 = function_0;
}
protoOf(sam$kotlin_Comparator$0_4).l5 = function (a, b) {
  return this.ak_1(a, b);
};
protoOf(sam$kotlin_Comparator$0_4).compare = function (a, b) {
  return this.l5(a, b);
};
protoOf(sam$kotlin_Comparator$0_4).p1 = function () {
  return this.ak_1;
};
protoOf(sam$kotlin_Comparator$0_4).equals = function (other) {
  var tmp;
  if (!(other == null) ? isInterface(other, Comparator) : false) {
    var tmp_0;
    if (!(other == null) ? isInterface(other, FunctionAdapter) : false) {
      tmp_0 = equals(this.p1(), other.p1());
    } else {
      tmp_0 = false;
    }
    tmp = tmp_0;
  } else {
    tmp = false;
  }
  return tmp;
};
protoOf(sam$kotlin_Comparator$0_4).hashCode = function () {
  return hashCode_0(this.p1());
};
function MapLayout$Companion$treemap$lambda(a, b) {
  // Inline function 'kotlin.comparisons.compareValuesBy' call
  var tmp = b.x7_1;
  var tmp$ret$2 = a.x7_1;
  return compareValues(tmp, tmp$ret$2);
}
function distance($this, x, y) {
  var tmp;
  if ($this.qj() > 0) {
    var tmp0 = x - $this.lj_1.yi_1 / 2.0;
    // Inline function 'kotlin.math.hypot' call
    var y_0 = y - $this.lj_1.zi_1 / 2.0;
    tmp = hypot(tmp0, y_0) / $this.qj();
  } else {
    tmp = Infinity;
  }
  return tmp;
}
function Companion_17() {
  this.rj_1 = 0.22;
  this.sj_1 = 6;
  this.tj_1 = 4;
  this.uj_1 = 4.0;
  this.vj_1 = 100.0;
  this.wj_1 = 16.0;
  this.xj_1 = 2.0;
  this.yj_1 = 2;
}
protoOf(Companion_17).bk = function (tree, key) {
  var tmp;
  switch (key.xi_1.g1_1) {
    case 0:
      tmp = sunburst(this, tree, key);
      break;
    case 1:
      tmp = treemap(this, tree, key);
      break;
    case 2:
      tmp = cosmos(this, tree, key);
      break;
    default:
      noWhenBranchMatchedException();
      break;
  }
  return tmp;
};
protoOf(Companion_17).zj = function (tile) {
  var tmp = tile.a8_1 + 2.0;
  var tmp_0 = tile.b8_1 + 16.0;
  // Inline function 'kotlin.math.max' call
  var b = tile.c8_1 - 2 * 2.0;
  var tmp_1 = Math.max(1.0, b);
  // Inline function 'kotlin.math.max' call
  var b_0 = tile.d8_1 - 16.0 - 2.0;
  var tmp$ret$1 = Math.max(1.0, b_0);
  return new Area(tmp, tmp_0, tmp_1, tmp$ret$1);
};
var Companion_instance_17;
function Companion_getInstance_17() {
  return Companion_instance_17;
}
function MapLayout(key, elements, topLevel, rings, picture) {
  picture = picture === VOID ? null : picture;
  this.lj_1 = key;
  this.mj_1 = elements;
  this.nj_1 = topLevel;
  this.oj_1 = rings;
  this.pj_1 = picture;
}
protoOf(MapLayout).ck = function () {
  var tmp = 1 - 0.22;
  // Inline function 'kotlin.math.max' call
  var a = this.oj_1;
  return tmp / Math.max(a, 1);
};
protoOf(MapLayout).qj = function () {
  var tmp0 = this.lj_1.yi_1;
  // Inline function 'kotlin.math.min' call
  var b = this.lj_1.zi_1;
  // Inline function 'kotlin.math.max' call
  var b_0 = Math.min(tmp0, b) / 2.0 - 8;
  return Math.max(0.0, b_0);
};
protoOf(MapLayout).dk = function (depth) {
  return 0.22 + depth * this.ck();
};
protoOf(MapLayout).ek = function (x, y) {
  var tmp0_safe_receiver = this.pj_1;
  if (tmp0_safe_receiver == null)
    null;
  else {
    // Inline function 'kotlin.let' call
    return tmp0_safe_receiver.xg(numberToInt(x * tmp0_safe_receiver.qa_1 / this.lj_1.yi_1), numberToInt(y * tmp0_safe_receiver.ra_1 / this.lj_1.zi_1), 5);
  }
  var distance_0 = distance(this, x, y);
  var tmp0 = x - this.lj_1.yi_1 / 2.0;
  // Inline function 'kotlin.math.atan2' call
  var x_0 = this.lj_1.zi_1 / 2.0 - y;
  var angle = Math.atan2(tmp0, x_0);
  if (angle < 0)
    angle = angle + 2 * 3.141592653589793;
  var candidates = this.nj_1;
  var found = null;
  $l$loop: while (true) {
    var tmp0_0 = candidates;
    var tmp$ret$3;
    $l$block: {
      // Inline function 'kotlin.collections.firstOrNull' call
      var inductionVariable = tmp0_0.s_1;
      var last = tmp0_0.t_1;
      if (inductionVariable <= last)
        do {
          var element = inductionVariable;
          inductionVariable = inductionVariable + 1 | 0;
          var it = element;
          var element_0 = this.mj_1.o(it);
          if (this.lj_1.xi_1.equals(MapStyle_TREEMAP_getInstance()) ? element_0.si_1.i8(x, y) : angle >= element_0.qi_1 && angle < element_0.ri_1 && distance_0 >= this.dk(element_0.oi_1)) {
            tmp$ret$3 = element;
            break $l$block;
          }
        }
         while (!(element === last));
      tmp$ret$3 = null;
    }
    var tmp1_elvis_lhs = tmp$ret$3;
    var tmp;
    if (tmp1_elvis_lhs == null) {
      break $l$loop;
    } else {
      tmp = tmp1_elvis_lhs;
    }
    var hit = tmp;
    found = hit;
    candidates = this.mj_1.o(hit).ti_1;
  }
  return !(found == null) && this.lj_1.xi_1.equals(MapStyle_SUNBURST_getInstance()) && distance_0 >= this.dk(this.mj_1.o(found).oi_1 + 1 | 0) ? null : found;
};
protoOf(MapLayout).fk = function (x, y) {
  return this.lj_1.xi_1.equals(MapStyle_SUNBURST_getInstance()) && distance(this, x, y) < 0.22;
};
protoOf(MapLayout).gk = function (node) {
  var tmp0 = this.nj_1;
  var tmp$ret$0;
  $l$block: {
    // Inline function 'kotlin.collections.firstOrNull' call
    var inductionVariable = tmp0.s_1;
    var last = tmp0.t_1;
    if (inductionVariable <= last)
      do {
        var element = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        var it = element;
        if (this.mj_1.o(it).ui(node)) {
          tmp$ret$0 = element;
          break $l$block;
        }
      }
       while (!(element === last));
    tmp$ret$0 = null;
  }
  return tmp$ret$0;
};
function MapPalette() {
  MapPalette_instance = this;
  var tmp = this;
  // Inline function 'kotlin.intArrayOf' call
  tmp.bj_1 = new Int32Array([689407, 14122240, 4245728, 16725880, 16766474, 8535190, 14796945, 13114940]);
  this.cj_1 = 10000541;
}
protoOf(MapPalette).dj = function (index, count) {
  var slot = index % this.bj_1.length | 0;
  return index === (count - 1 | 0) && index > 0 && slot === 0 ? 1 : slot;
};
protoOf(MapPalette).hk = function (branch, depth, isDark) {
  var tmp = Pixel_instance;
  var tmp_0 = branch < 0 ? 10000541 : this.bj_1[branch % this.bj_1.length | 0];
  var tmp_1 = isDark ? 1973792 : 16777215;
  // Inline function 'kotlin.math.min' call
  var a = depth * 0.1;
  var tmp$ret$0 = Math.min(a, 0.5);
  return tmp.ab(tmp_0, tmp_1, tmp$ret$0);
};
var MapPalette_instance;
function MapPalette_getInstance() {
  if (MapPalette_instance == null)
    new MapPalette();
  return MapPalette_instance;
}
function Companion_18() {
}
protoOf(Companion_18).ik = function (node) {
  return new Position(node, node, 1.0);
};
var Companion_instance_18;
function Companion_getInstance_18() {
  return Companion_instance_18;
}
function Position(outer, inner, way) {
  this.jk_1 = outer;
  this.kk_1 = inner;
  this.lk_1 = way;
}
function Leg(outer, inner, from, to) {
  this.mk_1 = outer;
  this.nk_1 = inner;
  this.ok_1 = from;
  this.pk_1 = to;
}
function MapTrip(from, goal, tree) {
  this.qk_1 = goal;
  this.rk_1 = ArrayList_init_$Create$();
  var path = tree.i9(this.qk_1);
  var place = from.kk_1;
  if (!(from.jk_1 === from.kk_1)) {
    var goesIn = path.w(from.kk_1);
    this.rk_1.e(new Leg(from.jk_1, from.kk_1, from.lk_1, goesIn ? 1.0 : 0.0));
    if (!goesIn)
      place = from.jk_1;
  }
  while (!path.w(place)) {
    var parent = tree.c9(place);
    this.rk_1.e(new Leg(parent, place, 1.0, 0.0));
    place = parent;
  }
  var _iterator__ex2g4s = drop(path, path.y(place) + 1 | 0).g();
  while (_iterator__ex2g4s.h()) {
    var node = _iterator__ex2g4s.i();
    this.rk_1.e(new Leg(place, node, 0.0, 1.0));
    place = node;
  }
  var tmp = this;
  // Inline function 'kotlin.collections.sumOf' call
  var sum = 0;
  var _iterator__ex2g4s_0 = this.rk_1.g();
  while (_iterator__ex2g4s_0.h()) {
    var element = _iterator__ex2g4s_0.i();
    var tmp_0 = sum;
    // Inline function 'kotlin.math.abs' call
    var x = element.pk_1 - element.ok_1;
    sum = tmp_0 + Math.abs(x);
  }
  tmp.sk_1 = sum;
  var tmp_1 = this;
  var tmp_2;
  if (this.sk_1 === 0.0) {
    tmp_2 = 0.0;
  } else {
    // Inline function 'kotlin.math.min' call
    var b = 0.4 + 0.32 * this.sk_1;
    tmp_2 = Math.min(2.0, b);
  }
  tmp_1.tk_1 = tmp_2;
}
protoOf(MapTrip).uk = function () {
  // Inline function 'kotlin.collections.flatMap' call
  var tmp0 = this.rk_1;
  // Inline function 'kotlin.collections.flatMapTo' call
  var destination = ArrayList_init_$Create$();
  var _iterator__ex2g4s = tmp0.g();
  while (_iterator__ex2g4s.h()) {
    var element = _iterator__ex2g4s.i();
    var list = listOf_0([element.mk_1, element.nk_1]);
    addAll(destination, list);
  }
  return toSet(destination);
};
protoOf(MapTrip).vk = function (seconds) {
  var share = this.tk_1 > 0 ? seconds / this.tk_1 : 1.0;
  if (share >= 1)
    return Companion_instance_18.ik(this.qk_1);
  var tmp;
  if (share < 0.5) {
    // Inline function 'kotlin.math.max' call
    // Inline function 'kotlin.math.pow' call
    var this_0 = Math.max(share, 0.0);
    tmp = 4 * Math.pow(this_0, 3);
  } else {
    // Inline function 'kotlin.math.pow' call
    var this_1 = 2 - 2 * share;
    tmp = 1 - Math.pow(this_1, 3) / 2;
  }
  var eased = tmp;
  var left = eased * this.sk_1;
  var _iterator__ex2g4s = this.rk_1.g();
  while (_iterator__ex2g4s.h()) {
    var leg = _iterator__ex2g4s.i();
    // Inline function 'kotlin.math.abs' call
    var x = leg.pk_1 - leg.ok_1;
    var distance = Math.abs(x);
    if (left <= distance)
      return new Position(leg.mk_1, leg.nk_1, leg.ok_1 + (leg.pk_1 - leg.ok_1) * (distance > 0 ? left / distance : 1.0));
    left = left - distance;
  }
  return Companion_instance_18.ik(this.qk_1);
};
function between$mid($way, a, b) {
  return a + (b - a) * $way;
}
function turned($this, angle) {
  var outer = $this.al_1 + angle / (2 * 3.141592653589793) * ($this.bl_1 - $this.al_1);
  var tmp = Pixel_instance;
  var tmp_0 = outer - $this.xk_1;
  // Inline function 'kotlin.math.max' call
  var a = $this.yk_1 - $this.xk_1;
  var tmp$ret$0 = Math.max(a, 1.0E-12);
  return tmp.ia(tmp_0 / tmp$ret$0, 0.0, 1.0) * 2 * 3.141592653589793;
}
function radius($this, ring) {
  var tmp;
  if (ring < 0) {
    // Inline function 'kotlin.math.max' call
    var b = 1 + ring;
    tmp = 0.22 * Math.max(0.0, b);
  } else {
    // Inline function 'kotlin.math.min' call
    var b_0 = 0.22 + ring * $this.wk_1;
    tmp = Math.min(1.0, b_0);
  }
  return tmp;
}
function Companion_19() {
  Companion_instance_19 = this;
  this.fl_1 = new Area(0.0, 0.0, 1.0, 1.0);
}
protoOf(Companion_19).gl = function (layout) {
  return new MapCamera(layout.ck());
};
protoOf(Companion_19).hl = function (outer, inner, way) {
  var outerOpacity = 1 - Pixel_instance.na(0.7, 1.0, way);
  var innerOpacity = Pixel_instance.na(0.1, 0.7, way);
  var width = between$mid(way, outer.ck(), inner.ck());
  var tmp0_safe_receiver = outer.gk(inner.lj_1.wi_1);
  var tmp;
  if (tmp0_safe_receiver == null) {
    tmp = null;
  } else {
    // Inline function 'kotlin.let' call
    tmp = outer.mj_1.o(tmp0_safe_receiver);
  }
  var tmp1_elvis_lhs = tmp;
  var tmp_0;
  if (tmp1_elvis_lhs == null) {
    return to(new MapCamera(width, VOID, VOID, VOID, VOID, VOID, VOID, VOID, outerOpacity), new MapCamera(width, VOID, VOID, VOID, VOID, VOID, VOID, VOID, innerOpacity));
  } else {
    tmp_0 = tmp1_elvis_lhs;
  }
  var folder = tmp_0;
  if (outer.lj_1.xi_1.equals(MapStyle_SUNBURST_getInstance())) {
    var start = between$mid(way, 0.0, folder.qi_1);
    var end = between$mid(way, 2 * 3.141592653589793, folder.ri_1);
    return to(new MapCamera(width, start, end, way, VOID, VOID, VOID, VOID, outerOpacity), new MapCamera(width, start, end, way - 1, folder.qi_1, folder.ri_1, VOID, VOID, innerOpacity));
  }
  var full = new Area(0.0, 0.0, outer.lj_1.yi_1, outer.lj_1.zi_1);
  return to(new MapCamera(width, VOID, VOID, VOID, VOID, VOID, folder.si_1, folder.si_1.j8(full, way), outerOpacity), new MapCamera(width, VOID, VOID, VOID, VOID, VOID, full, Companion_instance_17.zj(folder.si_1).j8(full, way), innerOpacity));
};
var Companion_instance_19;
function Companion_getInstance_19() {
  if (Companion_instance_19 == null)
    new Companion_19();
  return Companion_instance_19;
}
function MapCamera(ringWidth, viewStart, viewEnd, shift, partStart, partEnd, from, to, opacity) {
  Companion_getInstance_19();
  viewStart = viewStart === VOID ? 0.0 : viewStart;
  viewEnd = viewEnd === VOID ? 2 * 3.141592653589793 : viewEnd;
  shift = shift === VOID ? 0.0 : shift;
  partStart = partStart === VOID ? 0.0 : partStart;
  partEnd = partEnd === VOID ? 2 * 3.141592653589793 : partEnd;
  from = from === VOID ? Companion_getInstance_19().fl_1 : from;
  to = to === VOID ? Companion_getInstance_19().fl_1 : to;
  opacity = opacity === VOID ? 1.0 : opacity;
  this.wk_1 = ringWidth;
  this.xk_1 = viewStart;
  this.yk_1 = viewEnd;
  this.zk_1 = shift;
  this.al_1 = partStart;
  this.bl_1 = partEnd;
  this.cl_1 = from;
  this.dl_1 = to;
  this.el_1 = opacity;
}
protoOf(MapCamera).il = function (element) {
  var start = turned(this, element.qi_1);
  var end = turned(this, element.ri_1);
  var inner = radius(this, element.oi_1 - this.zk_1);
  var outer = radius(this, (element.oi_1 + 1 | 0) - this.zk_1);
  var tmp;
  if (end - start > 1.0E-6 && outer - inner > 1.0E-6) {
    // Inline function 'kotlin.doubleArrayOf' call
    tmp = new Float64Array([start, end, inner, outer]);
  } else {
    tmp = null;
  }
  return tmp;
};
protoOf(MapCamera).jl = function (area) {
  var scaleX = this.dl_1.c8_1 / this.cl_1.c8_1;
  var scaleY = this.dl_1.d8_1 / this.cl_1.d8_1;
  return new Area(this.dl_1.a8_1 + (area.a8_1 - this.cl_1.a8_1) * scaleX, this.dl_1.b8_1 + (area.b8_1 - this.cl_1.b8_1) * scaleY, area.c8_1 * scaleX, area.d8_1 * scaleY);
};
function MapStyle_SUNBURST_getInstance() {
  MapStyle_initEntries();
  return MapStyle_SUNBURST_instance;
}
function MapStyle_TREEMAP_getInstance() {
  MapStyle_initEntries();
  return MapStyle_TREEMAP_instance;
}
function MapStyle_COSMOS_getInstance() {
  MapStyle_initEntries();
  return MapStyle_COSMOS_instance;
}
function worst($this, largest, smallest, row, side) {
  if (row <= 0 || side <= 0 || smallest <= 0)
    return Infinity;
  var sideSquared = side * side;
  var rowSquared = row * row;
  var tmp0 = sideSquared * largest / rowSquared;
  // Inline function 'kotlin.math.max' call
  var b = rowSquared / (sideSquared * smallest);
  return Math.max(tmp0, b);
}
function Squarify() {
}
protoOf(Squarify).af = function (values, bounds) {
  var total = sum(values);
  if (!(total > 0) || bounds.c8_1 <= 0 || bounds.d8_1 <= 0) {
    // Inline function 'kotlin.collections.map' call
    // Inline function 'kotlin.collections.mapTo' call
    var destination = ArrayList_init_$Create$_0(collectionSizeOrDefault(values, 10));
    var _iterator__ex2g4s = values.g();
    while (_iterator__ex2g4s.h()) {
      var item = _iterator__ex2g4s.i();
      var tmp$ret$2 = new Area(bounds.a8_1, bounds.b8_1, 0.0, 0.0);
      destination.e(tmp$ret$2);
    }
    return destination;
  }
  var tmp = 0;
  var tmp_0 = values.j();
  var tmp_1 = new Float64Array(tmp_0);
  while (tmp < tmp_0) {
    var tmp_2 = tmp;
    tmp_1[tmp_2] = values.o(tmp_2) / total * bounds.c8_1 * bounds.d8_1;
    tmp = tmp + 1 | 0;
  }
  var areas = tmp_1;
  var result = ArrayList_init_$Create$_0(values.j());
  var rest = bounds;
  var start = 0;
  while (start < areas.length) {
    var tmp0 = rest.c8_1;
    // Inline function 'kotlin.math.min' call
    var b = rest.d8_1;
    var side = Math.min(tmp0, b);
    var end = start + 1 | 0;
    var row = areas[start];
    while (end < areas.length && worst(this, areas[start], areas[end], row + areas[end], side) <= worst(this, areas[start], areas[end - 1 | 0], row, side)) {
      row = row + areas[end];
      end = end + 1 | 0;
    }
    var isLast = end === areas.length;
    var horizontal = rest.c8_1 >= rest.d8_1;
    var thickness = isLast ? horizontal ? rest.c8_1 : rest.d8_1 : row > 0 ? row / side : 0.0;
    var offset = 0.0;
    var inductionVariable = start;
    var last = end;
    if (inductionVariable < last)
      do {
        var index = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        var length = row > 0 ? areas[index] / row * side : 0.0;
        result.e(horizontal ? new Area(rest.a8_1, rest.b8_1 + offset, thickness, length) : new Area(rest.a8_1 + offset, rest.b8_1, length, thickness));
        offset = offset + length;
      }
       while (inductionVariable < last);
    var tmp_3;
    if (horizontal) {
      var tmp_4 = rest.a8_1 + thickness;
      var tmp_5 = rest.b8_1;
      // Inline function 'kotlin.math.max' call
      var b_0 = rest.c8_1 - thickness;
      var tmp$ret$5 = Math.max(0.0, b_0);
      tmp_3 = new Area(tmp_4, tmp_5, tmp$ret$5, rest.d8_1);
    } else {
      var tmp_6 = rest.a8_1;
      var tmp_7 = rest.b8_1 + thickness;
      var tmp_8 = rest.c8_1;
      // Inline function 'kotlin.math.max' call
      var b_1 = rest.d8_1 - thickness;
      var tmp$ret$6 = Math.max(0.0, b_1);
      tmp_3 = new Area(tmp_6, tmp_7, tmp_8, tmp$ret$6);
    }
    rest = tmp_3;
    start = end;
  }
  return result;
};
var Squarify_instance;
function Squarify_getInstance() {
  return Squarify_instance;
}
function Disk(name) {
  this.kl_1 = new ScanTree('/' + name, name);
}
protoOf(Disk).ll = function () {
  return this.kl_1;
};
protoOf(Disk).add = function (parent, name, bytes, isFolder) {
  return this.kl_1.w8(parent, name, numberToLong(bytes), isFolder ? 1 : 0);
};
protoOf(Disk).finish = function () {
  this.kl_1.z8();
};
protoOf(Disk).name = function (node) {
  return this.kl_1.b9(node);
};
protoOf(Disk).size = function (node) {
  return toNumber(this.kl_1.d9(node));
};
protoOf(Disk).files = function (node) {
  return this.kl_1.e9(node);
};
protoOf(Disk).parent = function (node) {
  return this.kl_1.c9(node);
};
protoOf(Disk).isFolder = function (node) {
  return this.kl_1.h9(node);
};
protoOf(Disk).isRemoved = function (node) {
  return this.kl_1.k9(node);
};
protoOf(Disk).children = function (node) {
  return toIntArray(this.kl_1.g9(node));
};
protoOf(Disk).path = function (node) {
  return toIntArray(this.kl_1.i9(node));
};
protoOf(Disk).remove = function (node) {
  return this.kl_1.l9(node);
};
function _get_picture__n32swj($this) {
  return $this.ml_1.pj_1;
}
function View_0(disk, focus, style, width, height) {
  this.focus = focus;
  this.style = style;
  this.width = width;
  this.height = height;
  this.ml_1 = Companion_instance_17.bk(disk.kl_1, new LayoutKey(disk.kl_1.v8_1, this.focus, get_entries_0().o(this.style), this.width, this.height, 2.0));
  var tmp = this;
  var tmp0_safe_receiver = _get_picture__n32swj(this);
  var tmp1_elvis_lhs = tmp0_safe_receiver == null ? null : tmp0_safe_receiver.qa_1;
  tmp.columns = tmp1_elvis_lhs == null ? 0 : tmp1_elvis_lhs;
  var tmp_0 = this;
  var tmp0_safe_receiver_0 = _get_picture__n32swj(this);
  var tmp1_elvis_lhs_0 = tmp0_safe_receiver_0 == null ? null : tmp0_safe_receiver_0.ra_1;
  tmp_0.rows = tmp1_elvis_lhs_0 == null ? 0 : tmp1_elvis_lhs_0;
  var tmp_1 = this;
  var tmp0_safe_receiver_1 = _get_picture__n32swj(this);
  var tmp1_safe_receiver = tmp0_safe_receiver_1 == null ? null : tmp0_safe_receiver_1.sa_1;
  var tmp2_elvis_lhs = tmp1_safe_receiver == null ? null : tmp1_safe_receiver.we_1;
  tmp_1.scale = tmp2_elvis_lhs == null ? '' : tmp2_elvis_lhs;
  this.radius = this.ml_1.qj();
  this.count = this.ml_1.mj_1.j();
}
protoOf(View_0).nl = function () {
  return this.focus;
};
protoOf(View_0).ol = function () {
  return this.style;
};
protoOf(View_0).kd = function () {
  return this.width;
};
protoOf(View_0).ld = function () {
  return this.height;
};
protoOf(View_0).pl = function () {
  return this.ml_1;
};
protoOf(View_0).ql = function () {
  return this.columns;
};
protoOf(View_0).rl = function () {
  return this.rows;
};
protoOf(View_0).sl = function () {
  return this.scale;
};
protoOf(View_0).qj = function () {
  return this.radius;
};
protoOf(View_0).x8 = function () {
  return this.count;
};
protoOf(View_0).tl = function () {
  return ensureNotNull(_get_picture__n32swj(this)).va_1;
};
protoOf(View_0).ul = function () {
  return ensureNotNull(_get_picture__n32swj(this)).wa_1;
};
protoOf(View_0).element = function (x, y) {
  var tmp0_elvis_lhs = this.ml_1.ek(x, y);
  return tmp0_elvis_lhs == null ? -1 : tmp0_elvis_lhs;
};
protoOf(View_0).isInCenter = function (x, y) {
  return this.ml_1.fk(x, y);
};
protoOf(View_0).node = function (index) {
  return this.ml_1.mj_1.o(index).ki_1;
};
protoOf(View_0).members = function (index) {
  return this.ml_1.mj_1.o(index).li_1.j();
};
protoOf(View_0).bytes = function (index) {
  return toNumber(this.ml_1.mj_1.o(index).ni_1);
};
protoOf(View_0).depth = function (index) {
  return this.ml_1.mj_1.o(index).oi_1;
};
protoOf(View_0).hasInside = function (index) {
  return !this.ml_1.mj_1.o(index).ti_1.p();
};
protoOf(View_0).color = function (index, isDark) {
  // Inline function 'kotlin.let' call
  var it = this.ml_1.mj_1.o(index);
  return MapPalette_getInstance().hk(it.pi_1, it.oi_1, isDark);
};
protoOf(View_0).tags = function () {
  // Inline function 'kotlin.collections.map' call
  var this_0 = ensureNotNull(_get_picture__n32swj(this)).ya_1;
  // Inline function 'kotlin.collections.mapTo' call
  var destination = ArrayList_init_$Create$_0(collectionSizeOrDefault(this_0, 10));
  var _iterator__ex2g4s = this_0.g();
  while (_iterator__ex2g4s.h()) {
    var item = _iterator__ex2g4s.i();
    var tmp = item.dg_1;
    var tmp_0 = item.hg_1 ? 1.0 : 0.0;
    var tmp_1 = item.ig_1 ? 1.0 : 0.0;
    var tmp0_elvis_lhs = item.jg_1;
    var tmp_2 = tmp0_elvis_lhs == null ? -1.0 : tmp0_elvis_lhs;
    var tmp_3 = item.kg_1 ? 1.0 : 0.0;
    var tmp_4 = item.lg_1 ? 1.0 : 0.0;
    var tmp_5 = item.mg_1 ? 1.0 : 0.0;
    var tmp1_elvis_lhs = item.og_1;
    // Inline function 'kotlin.doubleArrayOf' call
    var tmp$ret$2 = new Float64Array([tmp, item.eg_1, item.fg_1, item.gg_1, tmp_0, tmp_1, tmp_2, tmp_3, tmp_4, tmp_5, tmp1_elvis_lhs == null ? -1.0 : tmp1_elvis_lhs]);
    destination.e(tmp$ret$2);
  }
  // Inline function 'kotlin.collections.toTypedArray' call
  return copyToArray(destination);
};
protoOf(View_0).place = function (index) {
  return place(this.ml_1, index, null);
};
function Flight(disk, from, to_0) {
  this.vl_1 = disk;
  this.wl_1 = from;
  this.xl_1 = to_0;
  this.yl_1 = new MapTrip(Companion_instance_18.ik(this.wl_1.focus), this.xl_1.focus, this.vl_1.kl_1);
  var tmp = this;
  // Inline function 'kotlin.collections.associateWith' call
  var this_0 = this.yl_1.uk();
  var result = LinkedHashMap_init_$Create$_0(coerceAtLeast(mapCapacity(collectionSizeOrDefault(this_0, 10)), 16));
  // Inline function 'kotlin.collections.associateWithTo' call
  var _iterator__ex2g4s = this_0.g();
  while (_iterator__ex2g4s.h()) {
    var element = _iterator__ex2g4s.i();
    var tmp$ret$2 = element === this.wl_1.focus ? this.wl_1 : element === this.xl_1.focus ? this.xl_1 : new View_0(this.vl_1, element, this.xl_1.style, this.xl_1.width, this.xl_1.height);
    result.p2(element, tmp$ret$2);
  }
  tmp.zl_1 = result;
  this.am_1 = this.yl_1.vk(0.0);
  this.bm_1 = null;
  this.cm_1 = null;
  this.dm_1 = to(-1, -1);
  this.seconds = this.yl_1.tk_1;
}
protoOf(Flight).em = function () {
  return this.seconds;
};
protoOf(Flight).move = function (time) {
  this.am_1 = this.yl_1.vk(time);
  var outer = getValue(this.zl_1, this.am_1.jk_1);
  var inner = getValue(this.zl_1, this.am_1.kk_1);
  if (!(this.xl_1.style === 2)) {
    this.bm_1 = Companion_getInstance_19().hl(outer.ml_1, inner.ml_1, this.am_1.lk_1);
    return Unit_instance;
  }
  if (!this.dm_1.equals(to(this.am_1.jk_1, this.am_1.kk_1))) {
    this.dm_1 = to(this.am_1.jk_1, this.am_1.kk_1);
    this.cm_1 = outer === inner ? null : new CosmosZoom(ensureNotNull(outer.ml_1.pj_1), ensureNotNull(inner.ml_1.pj_1), this.am_1.kk_1);
  }
};
protoOf(Flight).tl = function () {
  var tmp0_safe_receiver = this.cm_1;
  var tmp1_elvis_lhs = tmp0_safe_receiver == null ? null : tmp0_safe_receiver.dd(this.am_1.lk_1);
  return tmp1_elvis_lhs == null ? this.xl_1.pixels : tmp1_elvis_lhs;
};
protoOf(Flight).fm = function () {
  return getValue(this.zl_1, this.am_1.jk_1);
};
protoOf(Flight).gm = function () {
  return getValue(this.zl_1, this.am_1.kk_1);
};
protoOf(Flight).hm = function () {
  return this.outer === this.inner ? 0.0 : ensureNotNull(this.bm_1).g6_1.el_1;
};
protoOf(Flight).im = function () {
  return this.outer === this.inner ? 1.0 : ensureNotNull(this.bm_1).h6_1.el_1;
};
protoOf(Flight).outerPlace = function (index) {
  return place(this.outer.ml_1, index, ensureNotNull(this.bm_1).g6_1);
};
protoOf(Flight).innerPlace = function (index) {
  return place(this.inner.ml_1, index, this.outer === this.inner ? null : ensureNotNull(this.bm_1).h6_1);
};
function Scene(disk, before, after, seed) {
  this.jm_1 = Companion_instance_11.qc(ensureNotNull(before.ml_1.pj_1), ensureNotNull(after.ml_1.pj_1), disk.kl_1, seed);
  var tmp = this;
  var tmp0_safe_receiver = this.jm_1;
  var tmp1_elvis_lhs = tmp0_safe_receiver == null ? null : tmp0_safe_receiver.bd_1;
  tmp.seconds = tmp1_elvis_lhs == null ? 0.0 : tmp1_elvis_lhs;
  var tmp_0 = this;
  var tmp0_safe_receiver_0 = this.jm_1;
  var tmp1_safe_receiver = tmp0_safe_receiver_0 == null ? null : tmp0_safe_receiver_0.vc_1;
  var tmp2_safe_receiver = tmp1_safe_receiver == null ? null : firstOrNull(tmp1_safe_receiver);
  var tmp3_safe_receiver = tmp2_safe_receiver == null ? null : tmp2_safe_receiver.u9_1;
  var tmp4_elvis_lhs = tmp3_safe_receiver == null ? null : tmp3_safe_receiver.f1_1;
  tmp_0.act = tmp4_elvis_lhs == null ? '' : tmp4_elvis_lhs;
}
protoOf(Scene).em = function () {
  return this.seconds;
};
protoOf(Scene).km = function () {
  return this.act;
};
protoOf(Scene).frame = function (time) {
  return ensureNotNull(this.jm_1).dd(time);
};
function place(layout, index, camera) {
  var element = layout.mj_1.o(index);
  if (layout.lj_1.xi_1.equals(MapStyle_SUNBURST_getInstance())) {
    return (camera == null ? Companion_getInstance_19().gl(layout) : camera).il(element);
  }
  var tmp2_elvis_lhs = camera == null ? null : camera.jl(element.si_1);
  var tile = tmp2_elvis_lhs == null ? element.si_1 : tmp2_elvis_lhs;
  // Inline function 'kotlin.doubleArrayOf' call
  return new Float64Array([tile.a8_1, tile.b8_1, tile.c8_1, tile.d8_1]);
}
function Math_0() {
}
protoOf(Math_0).hb = function (value) {
  // Inline function 'kotlin.math.floor' call
  var x = value + 0.5;
  var tmp$ret$0 = Math.floor(x);
  return numberToInt(tmp$ret$0);
};
var Math_instance;
function Math_getInstance() {
  return Math_instance;
}
function Character() {
}
protoOf(Character).gi = function (point) {
  return point >= 65536 ? 2 : 1;
};
var Character_instance;
function Character_getInstance() {
  return Character_instance;
}
function codePointAt(_this__u8e3s4, index) {
  var high = charCodeAt(_this__u8e3s4, index);
  if (!isHighSurrogate(high) || (index + 1 | 0) >= _this__u8e3s4.length || !isLowSurrogate(charCodeAt(_this__u8e3s4, index + 1 | 0))) {
    // Inline function 'kotlin.code' call
    return Char__toInt_impl_vasixd(high);
  }
  // Inline function 'kotlin.code' call
  var tmp = 65536 + ((Char__toInt_impl_vasixd(high) - 55296 | 0) << 10) | 0;
  // Inline function 'kotlin.code' call
  var this_0 = charCodeAt(_this__u8e3s4, index + 1 | 0);
  return tmp + (Char__toInt_impl_vasixd(this_0) - 56320 | 0) | 0;
}
function codePointCount(_this__u8e3s4, start, end) {
  var tmp0 = until(start, end);
  var tmp$ret$0;
  $l$block: {
    // Inline function 'kotlin.collections.count' call
    var tmp;
    if (isInterface(tmp0, Collection)) {
      tmp = tmp0.p();
    } else {
      tmp = false;
    }
    if (tmp) {
      tmp$ret$0 = 0;
      break $l$block;
    }
    var count = 0;
    var inductionVariable = tmp0.s_1;
    var last = tmp0.t_1;
    if (inductionVariable <= last)
      do {
        var element = inductionVariable;
        inductionVariable = inductionVariable + 1 | 0;
        var it = element;
        if (!isLowSurrogate(charCodeAt(_this__u8e3s4, it))) {
          count = count + 1 | 0;
          checkCountOverflow(count);
        }
      }
       while (!(element === last));
    tmp$ret$0 = count;
  }
  return tmp$ret$0;
}
//region block: post-declaration
protoOf(InternalHashMap).l3 = containsAllEntries;
defineProp(protoOf(View_0), 'pixels', protoOf(View_0).tl);
defineProp(protoOf(View_0), 'owners', protoOf(View_0).ul);
defineProp(protoOf(Flight), 'pixels', protoOf(Flight).tl);
defineProp(protoOf(Flight), 'outer', protoOf(Flight).fm);
defineProp(protoOf(Flight), 'inner', protoOf(Flight).gm);
defineProp(protoOf(Flight), 'outerOpacity', protoOf(Flight).hm);
defineProp(protoOf(Flight), 'innerOpacity', protoOf(Flight).im);
//endregion
//region block: init
Companion_instance = new Companion();
Unit_instance = new Unit();
_stableSortingIsSupported = null;
Companion_instance_2 = new Companion_2();
Companion_instance_3 = new Companion_3();
Companion_instance_4 = new Companion_4();
Companion_instance_5 = new Companion_5();
EmptyIterator_instance = new EmptyIterator();
NaturalOrderComparator_instance = new NaturalOrderComparator();
Companion_instance_8 = new Companion_8();
Companion_instance_10 = new Companion_10();
Companion_instance_11 = new Companion_11();
Companion_instance_12 = new Companion_12();
Companion_instance_13 = new Companion_13();
Companion_instance_14 = new Companion_14();
Companion_instance_15 = new Companion_15();
Pixel_instance = new Pixel();
Companion_instance_17 = new Companion_17();
Companion_instance_18 = new Companion_18();
Squarify_instance = new Squarify();
Math_instance = new Math_0();
Character_instance = new Character();
//endregion
//region block: exports
export {
  Disk as Disk,
  View_0 as View,
  Flight as Flight,
  Scene as Scene,
};
//endregion
