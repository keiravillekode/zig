const std = @import("std");
const mem = std.mem;

pub const Error = error{
    /// The URL is not part of the API.
    NotFound,
    /// A request names a user that has not been added.
    UnknownUser,
    /// The user to add exists already.
    DuplicateUser,
} || std.json.ParseError(std.json.Scanner);

pub const RestApi = struct {
    // This struct, as well as its fields and methods, needs to be implemented.

    /// Creates an API whose initial state is the JSON `database`.
    /// Responses are allocated with `allocator`.
    pub fn init(allocator: mem.Allocator, database: []const u8) Error!RestApi {
        _ = allocator;
        _ = database;
        @compileError("please implement the init method");
    }

    pub fn deinit(self: *RestApi) void {
        _ = self;
        @compileError("please implement the deinit method");
    }

    /// Handles a GET request, and returns the response.
    /// Caller owns the returned memory.
    pub fn get(self: *const RestApi, url: []const u8, payload: ?[]const u8) Error![]u8 {
        _ = self;
        _ = url;
        _ = payload;
        @compileError("please implement the get method");
    }

    /// Handles a POST request, and returns the response.
    /// Caller owns the returned memory.
    pub fn post(self: *RestApi, url: []const u8, payload: []const u8) Error![]u8 {
        _ = self;
        _ = url;
        _ = payload;
        @compileError("please implement the post method");
    }
};
