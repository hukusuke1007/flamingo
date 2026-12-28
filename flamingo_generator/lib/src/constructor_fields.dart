import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:build/build.dart';

import 'annotated_field.dart';

/// The fields which a constructor, including that of the superclasses, sets.
class ConstructorFields {
  ConstructorFields._(this._resolver);

  /// [unknownParameters] are the names of the parameters whose original values
  /// are unknown when the instance is copied.
  static Future<ConstructorFields> of(
    ConstructorElement constructor, {
    required Set<String> unknownParameters,
    required Resolver resolver,
  }) async {
    final fields = ConstructorFields._(resolver);
    await fields._visit(constructor.baseElement, unknownParameters);
    return fields;
  }

  final Resolver _resolver;

  /// The fields whose values depend on the unknown parameters.
  final Set<FieldElement> unknown = {};

  /// The fields which are assigned by the parameters such as `this.name`, or in
  /// the body.
  final Set<FieldElement> assigned = {};

  /// Whether the body calls a method of the class, which can assign the fields.
  bool callsMethod = false;

  Future<void> _visit(ConstructorElement constructor, Set<String> names) async {
    final class$ = constructor.enclosingElement;
    if (flamingoClassChecker.isExactly(class$)) {
      return;
    }
    if (class$ is ClassElement && class$.isMixinApplication) {
      // `class A = B with C` has the constructors of B.
      await _visit(constructor.superConstructor!.baseElement, names);
      return;
    }
    final superNames = <String>{};
    for (final p in constructor.formalParameters) {
      final isUnknown = names.contains(p.name);
      switch (p) {
        case FieldFormalParameterElement(:final field?):
          assigned.add(field);
          if (isUnknown) {
            unknown.add(field);
          }
        case SuperFormalParameterElement(:final superConstructorParameter?)
            when isUnknown:
          superNames.add(superConstructorParameter.name!);
      }
    }

    final node = await _resolver.astNodeFor(
      constructor.firstFragment,
      resolve: true,
    );
    final (initializers, body) = switch (node) {
      ConstructorDeclaration(:final initializers, :final body) => (
        initializers,
        body,
      ),
      PrimaryConstructorDeclaration(body: final body?) => (
        body.initializers,
        body.body,
      ),
      _ => (const <ConstructorInitializer>[], null),
    };
    if (node == null && names.isNotEmpty) {
      unknown.addAll(
        class$.fields.where((f) => f.isFinal && !f.hasInitializer),
      );
    }
    var next = class$.supertype?.element.unnamedConstructor;
    for (final initializer in initializers) {
      switch (initializer) {
        case ConstructorFieldInitializer(:final fieldName, :final expression):
          if (_isFound(expression, names)) {
            unknown.addAll(_field(class$, fieldName.name));
          }
        case SuperConstructorInvocation(:final element, :final argumentList) ||
            RedirectingConstructorInvocation(
              :final element,
              :final argumentList,
            ):
          next = element;
          for (final argument in argumentList.arguments) {
            final name = argument.correspondingParameter?.name;
            if (name != null && _isFound(argument, names)) {
              superNames.add(name);
            }
          }
        case AssertInitializer():
          break;
      }
    }
    if (constructor.isPrimary) {
      for (final field in class$.fields.where((f) => f.hasInitializer)) {
        final node = await _resolver.astNodeFor(
          field.firstFragment,
          resolve: true,
        );
        if (node is VariableDeclaration && _isFound(node.initializer, names)) {
          unknown.add(field);
        }
      }
    }
    final assignments = _AssignmentFinder();
    body?.accept(assignments);
    callsMethod = callsMethod || assignments.callsMethod;
    for (final (name, value) in assignments.values) {
      final field = _field(class$, name);
      assigned.addAll(field);
      if (_isFound(value, names)) {
        unknown.addAll(field);
      }
    }
    if (next != null) {
      await _visit(next.baseElement, superNames);
    }
  }

  Iterable<FieldElement> _field(InterfaceElement class$, String name) => [
    for (final type in [class$, ...class$.allSupertypes.map((t) => t.element)])
      ?type.getField(name),
  ].take(1);

  bool _isFound(AstNode? node, Set<String> names) {
    final finder = _ParameterFinder(names);
    node?.accept(finder);
    return finder.isFound;
  }
}

/// Whether [node] is the parameter of a constructor.
bool isConstructorParameter(SimpleIdentifier node) {
  final element = node.element;
  return element is FormalParameterElement &&
      element.enclosingElement is ConstructorElement;
}

/// Finds the use of the parameters of [names].
class _ParameterFinder extends RecursiveAstVisitor<void> {
  _ParameterFinder(this.names);

  final Set<String> names;
  bool isFound = false;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    // The name of `this._name` is `name`, though it is used as `_name`.
    if (isConstructorParameter(node) && names.contains(node.element?.name)) {
      isFound = true;
    }
  }
}

/// Finds the assignments such as `name = value` and `this.name = value`.
class _AssignmentFinder extends RecursiveAstVisitor<void> {
  final List<(String name, Expression value)> values = [];
  bool callsMethod = false;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    super.visitMethodInvocation(node);
    final element = node.methodName.element;
    if (element is MethodElement &&
        !element.isStatic &&
        node.realTarget is ThisExpression?) {
      callsMethod = true;
    }
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    super.visitAssignmentExpression(node);
    final name = switch (node.leftHandSide) {
      SimpleIdentifier(:final name) => name,
      // Including `this..name = value`.
      PropertyAccess(realTarget: ThisExpression(), :final propertyName) =>
        propertyName.name,
      _ => null,
    };
    if (name != null && node.writeElement is SetterElement) {
      values.add((name, node.rightHandSide));
    }
  }
}
