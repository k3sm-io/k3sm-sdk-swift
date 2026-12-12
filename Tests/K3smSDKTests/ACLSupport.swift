/*
Copyright The k3sm Authors.

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

    http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
*/

import Darwin
import Foundation
import Testing

/// Removes every extended ACL entry from `path`, leaving only the mode bits.
/// The EACCES tests call it before `chmod(path, 0)`: an allow ACL grants read
/// whatever the mode bits say, and a file can inherit one from its directory.
func clearACL(_ path: String) throws {
    let empty = try #require(acl_init(0), "acl_init errno \(errno)")
    defer { acl_free(UnsafeMutableRawPointer(empty)) }
    try #require(acl_set_file(path, ACL_TYPE_EXTENDED, empty) == 0, "acl_set_file errno \(errno)")
}

/// Gives the current user an explicit allow-read ACL entry on `path`, the
/// shape a checkout's fixtures carried on a build host, through the system
/// `chmod +a` (an owner may set ACLs on its own file without root).
func addAllowReadACL(_ path: String) throws {
    let user = try #require(getpwuid(getuid())?.pointee.pw_name.map { String(cString: $0) })
    let chmod = Process()
    chmod.executableURL = URL(fileURLWithPath: "/bin/chmod")
    chmod.arguments = ["+a", "user:\(user) allow read,readattr,readsecurity", path]
    try chmod.run()
    chmod.waitUntilExit()
    try #require(chmod.terminationStatus == 0, "chmod +a exited \(chmod.terminationStatus)")
}
